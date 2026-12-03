# A3 — Cenário 6: Sistema de Gestão de Transporte de Cargas

| Pasta / arquivo | Conteúdo |
|---|---|
| `sql/01_schema.sql` | Criação das tabelas, PKs, FKs, UNIQUE e CHECK (modelo físico) |
| `sql/02_dados_teste.sql` | Dados fictícios para testes |
| `sql/03_consultas.sql` | Exemplos de SELECT, UPDATE, DELETE e testes de restrição |
| `diagramas/conceitual.drawio` | Modelo conceitual (notação Martin) — abrir em https://app.diagrams.net |
| `diagramas/logico.drawio` | Modelo lógico relacional (notação Martin) |
| `app/` | Interface web (Flask) com CRUD de todas as tabelas |
| `Documento A3 - Cenario 6 - Preenchido.docx` | Documento da avaliação preenchido |

## 1. Criar o banco (PostgreSQL)

```bash
psql -U postgres -c "CREATE DATABASE transporte_cargas ENCODING 'UTF8' TEMPLATE template0;"
psql -U postgres -d transporte_cargas -f sql/01_schema.sql
psql -U postgres -d transporte_cargas -f sql/02_dados_teste.sql
```

(Ou abra os arquivos no pgAdmin, na Query Tool do banco `transporte_cargas`, e execute na ordem.)

## 2. Rodar a interface

```bash
cd app
py -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python app.py
```

Abra http://localhost:5000.

Se o seu PostgreSQL pede senha, defina a conexão antes de rodar (PowerShell):

```powershell
$env:DATABASE_URL = "postgresql://postgres:SUA_SENHA@localhost:5432/transporte_cargas"
```

## 3. Versão publicada (Vercel + Supabase)

O sistema está no ar em **https://a3-transporte-cargas.vercel.app**.

- **Banco:** projeto `a3-transporte-cargas` no Supabase (região São Paulo), criado com os mesmos scripts `01` e `02`. As tabelas têm RLS ativado e a API pública do Supabase não tem acesso a elas; o app conecta direto no Postgres com o usuário `a3_app`, que só pode fazer SELECT, INSERT, UPDATE e DELETE nessas tabelas.
- **App:** o mesmo Flask da pasta `app/`, publicado como função Python na Vercel (`app/vercel.json`). A conexão usa o pooler do Supabase (porta 6543).
- **Variáveis na Vercel:** `DATABASE_URL` e `SECRET_KEY` (marcadas como secretas; não ficam no repositório).

Para publicar uma nova versão, de dentro da pasta `app`:

```powershell
vercel deploy --prod
```

## Roteiro sugerido para o vídeo (CRUD)

1. **SELECT** — Painel inicial e listas; use a busca em Clientes.
2. **INSERT** — Novo cliente; nova solicitação; em "Ver" da solicitação, adicione itens (o nº do item é gerado sequencialmente dentro da solicitação — entidade fraca).
3. **INSERT na associativa** — Em "Ver" de uma viagem, "+ Adicionar" em Cargas por viagem (PK composta viagem + solicitação).
4. **UPDATE** — Edite a situação de uma solicitação para EM_TRANSITO.
5. **DELETE** — Exclua uma ocorrência; exclua uma solicitação sem viagens e mostre que os itens saem junto (CASCADE).
6. **Restrições** — Tente cadastrar CNPJ repetido, ou excluir um cliente com solicitações: a tela mostra o erro e o nome da restrição do banco.
