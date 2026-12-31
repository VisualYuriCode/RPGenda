# API de contas do RPGenda (cadastro, login e os dados de cada usuário).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    RPGENDA_DB=/data/rpgenda.db

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# O banco fica no volume montado em /data; o processo não roda como root.
RUN useradd --system --uid 10001 rpgenda \
    && mkdir /data \
    && chown rpgenda /data
USER rpgenda
VOLUME /data
EXPOSE 8000

# Um worker só: o limite de tentativas de login vive na memória do processo.
CMD ["uvicorn", "app:criar_app", "--factory", "--host", "0.0.0.0", "--port", "8000", "--no-server-header"]
