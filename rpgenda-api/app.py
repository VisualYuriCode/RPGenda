"""API de contas do RPGenda: cadastro, login e os dados de cada usuário.

O app continua guardando tudo no aparelho e funciona sem rede; esta API é a cópia
que acompanha a conta. Os dados de um usuário são registros pequenos com nome
("quest:-3", "workout:2026-12-30T10:00:00.000"), e não um documento só, para que
cada envio caiba no limite de corpo do nginx do VPS e para que dois aparelhos da
mesma conta não apaguem o que o outro mudou.

Sobe com `uvicorn app:criar_app --factory`. O banco é um arquivo SQLite em RPGENDA_DB.
Administração: `python app.py redefinir-senha <usuário>` e
`python app.py excluir-usuario <usuário>`.
"""

import base64
import getpass
import hashlib
import hmac
import os
import re
import secrets
import sqlite3
import sys
import threading
import time
from contextlib import asynccontextmanager, closing
from pathlib import Path

from fastapi import Depends, FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse, Response
from pydantic import BaseModel, Field
from starlette.exceptions import HTTPException as StarletteHTTPException

USUARIO = re.compile(r"[A-Za-z0-9_.-]{3,30}")
SENHA_MIN, SENHA_MAX = 8, 128
CHAVE = re.compile(r"[a-z]{1,16}(:[A-Za-z0-9_.:+-]{1,60})?")

CORPO_MAX = 64 * 1024
VALOR_MAX = 60_000
REGISTROS_MAX = 5_000
BYTES_POR_USUARIO_MAX = 5 * 1024 * 1024

SESSAO_DIAS = 90
SESSOES_POR_USUARIO = 20

# scrypt com os parâmetros de custo recomendados pela OWASP para 32 MiB de memória.
SCRYPT_N, SCRYPT_R, SCRYPT_P = 2**15, 8, 3
# Cada hash ocupa 32 MiB: sem isso, uma rajada de logins estoura a memória do container.
_hashes_em_paralelo = threading.Semaphore(2)

ESQUEMA = """
CREATE TABLE IF NOT EXISTS users (
    -- AUTOINCREMENT: o id de uma conta excluída nunca volta para outra pessoa. O app
    -- guarda os dados no aparelho pelo id.
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT NOT NULL,
    username_key TEXT NOT NULL UNIQUE,
    password TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    rev INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at INTEGER NOT NULL,
    last_used INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_user ON sessions(user_id);
CREATE TABLE IF NOT EXISTS records (
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    key TEXT NOT NULL,
    value TEXT NOT NULL,
    PRIMARY KEY (user_id, key)
) WITHOUT ROWID;
"""


class Erro(Exception):
    def __init__(self, status: int, codigo: str, mensagem: str):
        self.status, self.codigo, self.mensagem = status, codigo, mensagem


def hash_senha(senha: str, sal: bytes | None = None) -> str:
    sal = sal or secrets.token_bytes(16)
    with _hashes_em_paralelo:
        chave = hashlib.scrypt(
            senha.encode(),
            salt=sal,
            n=SCRYPT_N,
            r=SCRYPT_R,
            p=SCRYPT_P,
            maxmem=64 * 1024 * 1024,
            dklen=32,
        )
    sal64, chave64 = base64.b64encode(sal).decode(), base64.b64encode(chave).decode()
    return f"scrypt${SCRYPT_N}${SCRYPT_R}${SCRYPT_P}${sal64}${chave64}"


def senha_confere(senha: str, guardada: str) -> bool:
    try:
        esquema, n, r, p, sal, chave = guardada.split("$")
        if esquema != "scrypt":
            return False
        with _hashes_em_paralelo:
            calculada = hashlib.scrypt(
                senha.encode(),
                salt=base64.b64decode(sal),
                n=int(n),
                r=int(r),
                p=int(p),
                maxmem=64 * 1024 * 1024,
                dklen=32,
            )
        return hmac.compare_digest(calculada, base64.b64decode(chave))
    except ValueError:
        return False


def validar_senha(senha: str) -> None:
    if not SENHA_MIN <= len(senha) <= SENHA_MAX:
        raise Erro(422, "senha_invalida", f"A senha deve ter de {SENHA_MIN} a {SENHA_MAX} caracteres.")


class Limite:
    """Conta tentativas por chave numa janela de tempo. Vive na memória do processo: o
    serviço roda com um worker só e reiniciar zera as contagens, o que é aceitável."""

    def __init__(self):
        self._tentativas: dict[tuple[str, str], list[float]] = {}
        self._trava = threading.Lock()

    def _recentes(self, chave: tuple[str, str], janela: float, agora: float) -> list[float]:
        recentes = [t for t in self._tentativas.get(chave, ()) if agora - t < janela]
        if recentes:
            self._tentativas[chave] = recentes
        else:
            self._tentativas.pop(chave, None)
        return recentes

    def esgotado(self, grupo: str, quem: str, maximo: int, janela: float) -> bool:
        with self._trava:
            return len(self._recentes((grupo, quem), janela, time.monotonic())) >= maximo

    def registrar(self, grupo: str, quem: str, janela: float) -> None:
        agora = time.monotonic()
        with self._trava:
            self._recentes((grupo, quem), janela, agora)
            self._tentativas.setdefault((grupo, quem), []).append(agora)
            if len(self._tentativas) > 50_000:
                self._tentativas.clear()

    def limpar(self, grupo: str, quem: str) -> None:
        with self._trava:
            self._tentativas.pop((grupo, quem), None)


class Credenciais(BaseModel):
    username: str = Field(max_length=200)
    password: str = Field(max_length=1000)


class Alteracao(BaseModel):
    base_rev: int = Field(ge=0)
    set: dict[str, str] = Field(default_factory=dict)
    delete: list[str] = Field(default_factory=list)


def abrir(caminho: Path) -> sqlite3.Connection:
    # isolation_level=None: as transações são abertas à mão, com BEGIN IMMEDIATE.
    db = sqlite3.connect(caminho, timeout=10, isolation_level=None, check_same_thread=False)
    db.execute("PRAGMA foreign_keys = ON")
    db.execute("PRAGMA journal_mode = WAL")
    db.execute("PRAGMA synchronous = NORMAL")
    return db


def copia_diaria(caminho: Path, parar: threading.Event) -> None:
    """Uma cópia íntegra do banco por dia da semana, ao lado dele: sete dias para voltar
    atrás de um erro. Não substitui um backup fora do servidor."""
    pasta = caminho.parent / "backups"
    while True:
        try:
            pasta.mkdir(exist_ok=True)
            destino = pasta / f"rpgenda-{time.strftime('%a').lower()}.db"
            with closing(abrir(caminho)) as origem, closing(sqlite3.connect(destino)) as copia:
                origem.backup(copia)
        except (OSError, sqlite3.Error) as erro:
            print(f"cópia diária falhou: {erro}", file=sys.stderr)
        if parar.wait(24 * 3600):
            return


def criar_app(caminho_db: str | Path | None = None, copias: bool = True) -> FastAPI:
    caminho = Path(caminho_db or os.environ.get("RPGENDA_DB", "/data/rpgenda.db"))
    with closing(abrir(caminho)) as db:
        db.executescript(ESQUEMA)

    limite = Limite()
    # Comparar com um hash de verdade quando o usuário não existe deixa a resposta com o
    # mesmo tempo nos dois casos, sem revelar quais nomes estão cadastrados.
    hash_de_ninguem = hash_senha(secrets.token_urlsafe(16))

    @asynccontextmanager
    async def ciclo(_: FastAPI):
        parar = threading.Event()
        if copias:
            threading.Thread(target=copia_diaria, args=(caminho, parar), daemon=True).start()
        yield
        parar.set()

    app = FastAPI(lifespan=ciclo, docs_url=None, redoc_url=None, openapi_url=None)

    @app.exception_handler(Erro)
    async def _erro(_: Request, erro: Erro):
        return JSONResponse({"error": erro.codigo, "message": erro.mensagem}, erro.status)

    @app.exception_handler(RequestValidationError)
    async def _invalido(_: Request, __: RequestValidationError):
        return JSONResponse({"error": "invalido", "message": "Dados inválidos."}, 422)

    @app.exception_handler(StarletteHTTPException)
    async def _http(_: Request, erro: StarletteHTTPException):
        return JSONResponse({"error": "http", "message": "Requisição inválida."}, erro.status_code)

    @app.middleware("http")
    async def _corpo_pequeno(request: Request, proximo):
        if request.method in ("POST", "PUT", "PATCH"):
            tamanho = request.headers.get("content-length", "")
            if not tamanho.isdigit():
                return JSONResponse({"error": "tamanho", "message": "Informe o tamanho."}, 411)
            if int(tamanho) > CORPO_MAX:
                return JSONResponse({"error": "grande", "message": "Envio grande demais."}, 413)
        resposta = await proximo(request)
        # Tokens e treinos não ficam no cache do navegador.
        resposta.headers["Cache-Control"] = "no-store"
        return resposta

    def banco():
        with closing(abrir(caminho)) as db:
            yield db

    def ip(request: Request) -> str:
        # O nginx do site grava aqui o endereço de quem chamou; só ele alcança este serviço.
        return request.headers.get("x-real-ip") or (request.client.host if request.client else "")

    def abrir_sessao(db: sqlite3.Connection, usuario_id: int) -> str:
        token = secrets.token_urlsafe(32)
        agora = int(time.time())
        db.execute("BEGIN IMMEDIATE")
        db.execute(
            "INSERT INTO sessions (token_hash, user_id, created_at, last_used) VALUES (?, ?, ?, ?)",
            (hashlib.sha256(token.encode()).hexdigest(), usuario_id, agora, agora),
        )
        db.execute(
            "DELETE FROM sessions WHERE user_id = ? AND token_hash NOT IN ("
            "SELECT token_hash FROM sessions WHERE user_id = ? ORDER BY last_used DESC LIMIT ?)",
            (usuario_id, usuario_id, SESSOES_POR_USUARIO),
        )
        db.execute("COMMIT")
        return token

    def sessao(request: Request, db: sqlite3.Connection = Depends(banco)) -> tuple[int, str]:
        """Devolve o id do usuário e o hash do token; 401 sem uma sessão válida."""
        tipo, _, token = request.headers.get("authorization", "").partition(" ")
        nao_autenticado = Erro(401, "sessao_invalida", "Entre na sua conta de novo.")
        if tipo.lower() != "bearer" or not token:
            raise nao_autenticado
        token_hash = hashlib.sha256(token.encode()).hexdigest()
        linha = db.execute(
            "SELECT user_id, last_used FROM sessions WHERE token_hash = ?", (token_hash,)
        ).fetchone()
        agora = int(time.time())
        if linha is None or agora - linha[1] > SESSAO_DIAS * 86400:
            raise nao_autenticado
        if agora - linha[1] > 3600:
            db.execute("UPDATE sessions SET last_used = ? WHERE token_hash = ?", (agora, token_hash))
        return linha[0], token_hash

    @app.get("/api/health")
    def health():
        return {"ok": True}

    @app.post("/api/auth/register", status_code=201)
    def cadastrar(dados: Credenciais, request: Request, db: sqlite3.Connection = Depends(banco)):
        if limite.esgotado("cadastro", ip(request), 10, 3600):
            raise Erro(429, "muitas_tentativas", "Muitas contas criadas daqui. Tente mais tarde.")
        nome = dados.username.strip()
        if not USUARIO.fullmatch(nome):
            raise Erro(
                422,
                "usuario_invalido",
                "O usuário deve ter de 3 a 30 letras, números, ponto, hífen ou sublinhado.",
            )
        validar_senha(dados.password)
        existe = Erro(409, "usuario_existe", "Este usuário já existe. Escolha outro nome.")
        # Antes do hash, que é caro de propósito: um nome repetido não custa CPU.
        if db.execute("SELECT 1 FROM users WHERE username_key = ?", (nome.lower(),)).fetchone():
            raise existe
        senha = hash_senha(dados.password)
        try:
            usuario_id = db.execute(
                "INSERT INTO users (username, username_key, password, created_at) VALUES (?, ?, ?, ?)",
                (nome, nome.lower(), senha, int(time.time())),
            ).lastrowid
        except sqlite3.IntegrityError:
            raise existe from None
        limite.registrar("cadastro", ip(request), 3600)
        return {"token": abrir_sessao(db, usuario_id), "user": {"id": usuario_id, "username": nome}}

    @app.post("/api/auth/login")
    def entrar(dados: Credenciais, request: Request, db: sqlite3.Connection = Depends(banco)):
        chave = dados.username.strip().lower()
        if limite.esgotado("login-ip", ip(request), 30, 900) or limite.esgotado(
            "login-usuario", chave, 10, 900
        ):
            raise Erro(429, "muitas_tentativas", "Muitas tentativas. Espere alguns minutos.")
        linha = db.execute(
            "SELECT id, username, password FROM users WHERE username_key = ?", (chave,)
        ).fetchone()
        confere = senha_confere(dados.password, linha[2] if linha else hash_de_ninguem)
        if linha is None or not confere:
            limite.registrar("login-ip", ip(request), 900)
            limite.registrar("login-usuario", chave, 900)
            raise Erro(401, "credenciais", "Usuário ou senha incorretos.")
        limite.limpar("login-usuario", chave)
        return {"token": abrir_sessao(db, linha[0]), "user": {"id": linha[0], "username": linha[1]}}

    @app.post("/api/auth/logout", status_code=204)
    def sair(quem: tuple[int, str] = Depends(sessao), db: sqlite3.Connection = Depends(banco)):
        db.execute("DELETE FROM sessions WHERE token_hash = ?", (quem[1],))
        return Response(status_code=204)

    @app.get("/api/data")
    def ler(
        if_rev: int | None = None,
        quem: tuple[int, str] = Depends(sessao),
        db: sqlite3.Connection = Depends(banco),
    ):
        db.execute("BEGIN")
        rev = db.execute("SELECT rev FROM users WHERE id = ?", (quem[0],)).fetchone()[0]
        # O app pergunta a cada volta ao primeiro plano: sem novidade, a resposta é só a revisão.
        registros = None
        if rev != if_rev:
            registros = dict(
                db.execute("SELECT key, value FROM records WHERE user_id = ?", (quem[0],))
            )
        db.execute("COMMIT")
        return {"rev": rev, "records": registros}

    @app.post("/api/data")
    def gravar(
        dados: Alteracao,
        quem: tuple[int, str] = Depends(sessao),
        db: sqlite3.Connection = Depends(banco),
    ):
        for chave in [*dados.set, *dados.delete]:
            if not CHAVE.fullmatch(chave):
                raise Erro(422, "chave_invalida", "Nome de registro inválido.")
        if any(len(valor) > VALOR_MAX for valor in dados.set.values()):
            raise Erro(413, "grande", "Registro grande demais.")
        usuario_id = quem[0]
        db.execute("BEGIN IMMEDIATE")
        try:
            rev = db.execute("SELECT rev FROM users WHERE id = ?", (usuario_id,)).fetchone()[0]
            if dados.base_rev != rev:
                # Outro aparelho gravou depois da última leitura deste: ele lê de novo,
                # junta as mudanças e reenvia.
                db.execute("ROLLBACK")
                return JSONResponse({"error": "conflito", "message": "Dados mudaram.", "rev": rev}, 409)
            db.executemany(
                "DELETE FROM records WHERE user_id = ? AND key = ?",
                [(usuario_id, chave) for chave in dados.delete],
            )
            db.executemany(
                "INSERT INTO records (user_id, key, value) VALUES (?, ?, ?) "
                "ON CONFLICT (user_id, key) DO UPDATE SET value = excluded.value",
                [(usuario_id, chave, valor) for chave, valor in dados.set.items()],
            )
            quantos, ocupado = db.execute(
                "SELECT COUNT(*), COALESCE(SUM(LENGTH(CAST(value AS BLOB))), 0) "
                "FROM records WHERE user_id = ?",
                (usuario_id,),
            ).fetchone()
            if quantos > REGISTROS_MAX or ocupado > BYTES_POR_USUARIO_MAX:
                raise Erro(413, "cota", "Limite de dados da conta atingido.")
            if dados.set or dados.delete:
                rev += 1
                db.execute("UPDATE users SET rev = ? WHERE id = ?", (rev, usuario_id))
            db.execute("COMMIT")
        except BaseException:
            if db.in_transaction:
                db.execute("ROLLBACK")
            raise
        return {"rev": rev}

    return app


def _administrar(argumentos: list[str]) -> int:
    if len(argumentos) != 2 or argumentos[0] not in ("redefinir-senha", "excluir-usuario"):
        print("uso: python app.py redefinir-senha <usuário> | excluir-usuario <usuário>")
        return 2
    comando, nome = argumentos
    with closing(abrir(Path(os.environ.get("RPGENDA_DB", "/data/rpgenda.db")))) as db:
        linha = db.execute(
            "SELECT id, username FROM users WHERE username_key = ?", (nome.lower(),)
        ).fetchone()
        if linha is None:
            print(f"Usuário '{nome}' não existe.")
            return 1
        if comando == "excluir-usuario":
            if input(f"Excluir '{linha[1]}' e todos os dados da conta? (sim/não) ") != "sim":
                return 1
            db.execute("DELETE FROM users WHERE id = ?", (linha[0],))
            print("Conta excluída.")
            return 0
        senha = getpass.getpass("Nova senha: ")
        try:
            validar_senha(senha)
        except Erro as erro:
            print(erro.mensagem)
            return 1
        db.execute("BEGIN IMMEDIATE")
        db.execute("UPDATE users SET password = ? WHERE id = ?", (hash_senha(senha), linha[0]))
        # Quem tinha a senha antiga perde o acesso nos aparelhos em que já estava.
        db.execute("DELETE FROM sessions WHERE user_id = ?", (linha[0],))
        db.execute("COMMIT")
        print("Senha redefinida. O usuário precisa entrar de novo.")
        return 0


if __name__ == "__main__":
    sys.exit(_administrar(sys.argv[1:]))
