"""Testes da API de contas. Rodar com `pytest` dentro desta pasta."""

import sqlite3

import pytest
from fastapi.testclient import TestClient

import app as api


@pytest.fixture(autouse=True)
def hash_rapido(monkeypatch):
    # O custo de produção deixa cada cadastro e login com centenas de milissegundos.
    monkeypatch.setattr(api, "SCRYPT_N", 2**4)


@pytest.fixture
def cliente(tmp_path):
    with TestClient(api.criar_app(tmp_path / "rpgenda.db", copias=False)) as c:
        yield c


def conta(cliente, nome="Gab", senha="senha-secreta"):
    resposta = cliente.post("/api/auth/register", json={"username": nome, "password": senha})
    assert resposta.status_code == 201, resposta.text
    return {"Authorization": f"Bearer {resposta.json()['token']}"}


def test_cadastro_login_e_logout(cliente):
    cabecalho = conta(cliente)
    assert cliente.get("/api/data", headers=cabecalho).json() == {"rev": 0, "records": {}}

    # O nome não diferencia maiúsculas; a resposta devolve como foi cadastrado.
    entrou = cliente.post("/api/auth/login", json={"username": "gab", "password": "senha-secreta"})
    assert entrou.status_code == 200
    assert entrou.json()["user"]["username"] == "Gab"

    assert entrou.headers["cache-control"] == "no-store"
    assert cliente.post("/api/auth/logout", headers=cabecalho).status_code == 204
    assert cliente.get("/api/data", headers=cabecalho).status_code == 401
    # A outra sessão da mesma conta continua valendo.
    outro = {"Authorization": f"Bearer {entrou.json()['token']}"}
    assert cliente.get("/api/data", headers=outro).status_code == 200


def test_senha_nao_fica_em_texto_no_banco(cliente, tmp_path):
    conta(cliente, senha="senha-secreta")
    with sqlite3.connect(tmp_path / "rpgenda.db") as db:
        guardada = db.execute("SELECT password FROM users").fetchone()[0]
        token = db.execute("SELECT token_hash FROM sessions").fetchone()[0]
    assert guardada.startswith("scrypt$") and "senha-secreta" not in guardada
    assert len(token) == 64


@pytest.mark.parametrize(
    ("nome", "senha", "codigo"),
    [
        ("ab", "senha-secreta", "usuario_invalido"),
        ("nome com espaço", "senha-secreta", "usuario_invalido"),
        ("x" * 31, "senha-secreta", "usuario_invalido"),
        ("Gab", "curta", "senha_invalida"),
        ("Gab", "x" * 129, "senha_invalida"),
    ],
)
def test_cadastro_recusa_dados_invalidos(cliente, nome, senha, codigo):
    resposta = cliente.post("/api/auth/register", json={"username": nome, "password": senha})
    assert resposta.status_code == 422
    assert resposta.json()["error"] == codigo


def test_usuario_repetido(cliente):
    conta(cliente, "Gab")
    repetido = cliente.post(
        "/api/auth/register", json={"username": "GAB", "password": "outra-senha"}
    )
    assert repetido.status_code == 409
    assert repetido.json()["error"] == "usuario_existe"


def test_login_errado_nao_diz_se_o_usuario_existe(cliente):
    conta(cliente, "Gab")
    senha = cliente.post("/api/auth/login", json={"username": "Gab", "password": "errada-123"})
    ninguem = cliente.post("/api/auth/login", json={"username": "Zed", "password": "errada-123"})
    assert senha.status_code == ninguem.status_code == 401
    assert senha.json() == ninguem.json()


def test_login_bloqueia_depois_de_muitas_tentativas(cliente):
    conta(cliente, "Gab")
    for _ in range(10):
        errou = cliente.post("/api/auth/login", json={"username": "Gab", "password": "errada-123"})
        assert errou.status_code == 401
    # Bloqueado mesmo com a senha certa, até a janela passar.
    certo = cliente.post("/api/auth/login", json={"username": "Gab", "password": "senha-secreta"})
    assert certo.status_code == 429


def test_dados_exigem_sessao(cliente):
    assert cliente.get("/api/data").status_code == 401
    assert cliente.get("/api/data", headers={"Authorization": "Bearer nada"}).status_code == 401
    assert cliente.post("/api/data", json={"base_rev": 0}).status_code == 401


def test_gravar_ler_e_apagar_registros(cliente):
    cabecalho = conta(cliente)
    gravou = cliente.post(
        "/api/data",
        headers=cabecalho,
        json={"base_rev": 0, "set": {"meta": "{}", "quest:-1": '{"nome":"Treino A"}'}},
    )
    assert gravou.json() == {"rev": 1}
    mudou = cliente.post(
        "/api/data",
        headers=cabecalho,
        json={"base_rev": 1, "set": {"quest:-1": '{"nome":"Treino B"}'}, "delete": ["meta"]},
    )
    assert mudou.json() == {"rev": 2}
    assert cliente.get("/api/data", headers=cabecalho).json() == {
        "rev": 2,
        "records": {"quest:-1": '{"nome":"Treino B"}'},
    }
    # Um envio vazio confirma a revisão sem criar outra.
    assert cliente.post("/api/data", headers=cabecalho, json={"base_rev": 2}).json() == {"rev": 2}
    # Quem já tem a revisão atual não recebe os registros de novo.
    em_dia = cliente.get("/api/data", headers=cabecalho, params={"if_rev": 2})
    assert em_dia.json() == {"rev": 2, "records": None}
    atrasado = cliente.get("/api/data", headers=cabecalho, params={"if_rev": 1})
    assert atrasado.json()["records"] == {"quest:-1": '{"nome":"Treino B"}'}


def test_revisao_antiga_recebe_conflito_e_nada_e_gravado(cliente):
    cabecalho = conta(cliente)
    cliente.post("/api/data", headers=cabecalho, json={"base_rev": 0, "set": {"meta": "1"}})
    atrasado = cliente.post(
        "/api/data", headers=cabecalho, json={"base_rev": 0, "set": {"meta": "2"}}
    )
    assert atrasado.status_code == 409
    assert atrasado.json()["rev"] == 1
    assert cliente.get("/api/data", headers=cabecalho).json()["records"] == {"meta": "1"}


def test_cada_conta_ve_so_os_seus_dados(cliente):
    gab, yuri = conta(cliente, "Gab"), conta(cliente, "Yuri")
    cliente.post("/api/data", headers=gab, json={"base_rev": 0, "set": {"meta": "do gab"}})
    assert cliente.get("/api/data", headers=yuri).json() == {"rev": 0, "records": {}}
    cliente.post("/api/data", headers=yuri, json={"base_rev": 0, "delete": ["meta"]})
    assert cliente.get("/api/data", headers=gab).json()["records"] == {"meta": "do gab"}


def test_limites_de_chave_valor_e_cota(cliente, monkeypatch):
    cabecalho = conta(cliente)

    def enviar(registros):
        return cliente.post("/api/data", headers=cabecalho, json={"base_rev": 0, "set": registros})

    assert enviar({"Chave Inválida": "1"}).status_code == 422
    assert enviar({"meta": "x" * (api.VALOR_MAX + 1)}).status_code == 413
    assert enviar({"meta": "x" * (api.CORPO_MAX + 1)}).status_code == 413
    monkeypatch.setattr(api, "REGISTROS_MAX", 2)
    assert enviar({"quest:1": "1", "quest:2": "2", "quest:3": "3"}).status_code == 413
    # A cota desfaz o envio inteiro.
    assert cliente.get("/api/data", headers=cabecalho).json() == {"rev": 0, "records": {}}


def test_sessao_vencida(cliente, tmp_path):
    cabecalho = conta(cliente)
    with sqlite3.connect(tmp_path / "rpgenda.db") as db:
        db.execute("UPDATE sessions SET last_used = last_used - ?", (api.SESSAO_DIAS * 86400 + 1,))
    assert cliente.get("/api/data", headers=cabecalho).status_code == 401


def test_redefinir_senha_derruba_as_sessoes(cliente, tmp_path, monkeypatch):
    cabecalho = conta(cliente, "Gab", "senha-antiga")
    monkeypatch.setenv("RPGENDA_DB", str(tmp_path / "rpgenda.db"))
    monkeypatch.setattr(api.getpass, "getpass", lambda _: "senha-nova-1")
    assert api._administrar(["redefinir-senha", "gab"]) == 0
    assert cliente.get("/api/data", headers=cabecalho).status_code == 401
    antiga = cliente.post("/api/auth/login", json={"username": "Gab", "password": "senha-antiga"})
    nova = cliente.post("/api/auth/login", json={"username": "Gab", "password": "senha-nova-1"})
    assert (antiga.status_code, nova.status_code) == (401, 200)


def test_excluir_usuario_apaga_os_dados(cliente, tmp_path, monkeypatch):
    cabecalho = conta(cliente, "Gab")
    cliente.post("/api/data", headers=cabecalho, json={"base_rev": 0, "set": {"meta": "1"}})
    monkeypatch.setenv("RPGENDA_DB", str(tmp_path / "rpgenda.db"))
    monkeypatch.setattr("builtins.input", lambda _: "sim")
    assert api._administrar(["excluir-usuario", "Gab"]) == 0
    with sqlite3.connect(tmp_path / "rpgenda.db") as db:
        assert db.execute("SELECT COUNT(*) FROM records").fetchone()[0] == 0
        assert db.execute("SELECT COUNT(*) FROM sessions").fetchone()[0] == 0
