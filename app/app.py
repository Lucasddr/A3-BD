"""
Interface web — Sistema de Gestão de Transporte de Cargas
Flask + psycopg (PostgreSQL). Faz INSERT, UPDATE, DELETE e SELECT em todas as tabelas.

Conexão: variável de ambiente DATABASE_URL
  padrão: postgresql://postgres@localhost:5432/transporte_cargas
"""
import os
from datetime import date, datetime
from decimal import Decimal

import psycopg
from psycopg.rows import dict_row
from flask import Flask, abort, flash, g, redirect, render_template, request, url_for

DATABASE_URL = os.environ.get("DATABASE_URL", "postgresql://postgres@localhost:5432/transporte_cargas")

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "a3-transporte-cargas")

SITUACOES = ["ABERTA", "EM_TRANSITO", "ENTREGUE", "CANCELADA"]
CATEGORIAS_CNH = ["A", "B", "C", "D", "E", "AB", "AC", "AD", "AE"]
UFS = ["AC", "AL", "AP", "AM", "BA", "CE", "DF", "ES", "GO", "MA", "MT", "MS", "MG", "PA", "PB", "PR",
       "PE", "PI", "RJ", "RN", "RS", "RO", "RR", "SC", "SP", "SE", "TO"]


def F(name, label, kind="text", required=True, options=None, help=None):
    """Descreve um campo de formulário."""
    return dict(name=name, label=label, kind=kind, required=required, options=options, help=help)


def endereco(prefix="", label=""):
    p = prefix
    return [
        F(p + "logradouro", f"Logradouro{label}"),
        F(p + "numero", f"Número{label}"),
        F(p + "bairro", f"Bairro{label}"),
        F(p + "cidade", f"Cidade{label}"),
        F(p + "uf", f"UF{label}", "select", options=UFS),
        F(p + "cep", f"CEP{label}", help="8 dígitos, sem traço"),
    ]


# ---------------------------------------------------------------------------
# Configuração de cada entidade (tabela) exibida na interface
#   pk        : colunas da chave primária
#   identity  : PK gerada pelo banco (GENERATED ALWAYS AS IDENTITY)
#   seq       : (coluna_parcial, coluna_pai) -> número sequencial dentro do pai (entidade fraca)
#   children  : [(entidade_filha, coluna_fk)] exibidas na tela de detalhe
# ---------------------------------------------------------------------------
ENTITIES = {
    "clientes": dict(
        table="cliente", title="Clientes", singular="Cliente", pk=["cod_cliente"], identity=True,
        fields=[F("razao_social", "Razão social"), F("cnpj", "CNPJ", help="14 dígitos, só números"),
                F("telefone", "Telefone")] + endereco()[:2] + [F("complemento", "Complemento", required=False)] + endereco()[2:],
        list_sql="SELECT cod_cliente, razao_social, cnpj, telefone, cidade || '/' || uf AS cidade_uf FROM cliente",
        order="cod_cliente",
        list_cols=[("cod_cliente", "Código"), ("razao_social", "Razão social"), ("cnpj", "CNPJ"),
                   ("telefone", "Telefone"), ("cidade_uf", "Cidade/UF")],
        children=[("solicitacoes", "cod_cliente")],
    ),
    "motoristas": dict(
        table="motorista", title="Motoristas", singular="Motorista", pk=["id_motorista"], identity=True,
        fields=[F("nome", "Nome"), F("cpf", "CPF", help="11 dígitos, só números"),
                F("num_cnh", "Nº da CNH", help="11 dígitos"),
                F("categoria_cnh", "Categoria da CNH", "select", options=CATEGORIAS_CNH)],
        list_sql="SELECT * FROM motorista", order="id_motorista",
        list_cols=[("id_motorista", "ID"), ("nome", "Nome"), ("cpf", "CPF"), ("num_cnh", "CNH"),
                   ("categoria_cnh", "Categoria")],
        children=[("viagens", "id_motorista")],
    ),
    "veiculos": dict(
        table="veiculo", title="Veículos", singular="Veículo", pk=["placa"], identity=False,
        fields=[F("placa", "Placa", help="7 caracteres, ex.: ABC1D23"), F("num_frota", "Nº da frota"),
                F("marca", "Marca"), F("modelo", "Modelo"), F("ano_fabricacao", "Ano de fabricação", "int"),
                F("capacidade_max_kg", "Capacidade máxima (kg)", "number")],
        list_sql="SELECT * FROM veiculo", order="placa",
        list_cols=[("placa", "Placa"), ("num_frota", "Frota"), ("marca", "Marca"), ("modelo", "Modelo"),
                   ("ano_fabricacao", "Ano"), ("capacidade_max_kg", "Capacidade (kg)")],
        children=[("viagens", "placa")],
    ),
    "solicitacoes": dict(
        table="solicitacao", title="Solicitações", singular="Solicitação", pk=["num_solicitacao"], identity=True,
        fields=[F("cod_cliente", "Cliente", "fk", options="SELECT cod_cliente, razao_social FROM cliente ORDER BY 2"),
                F("data_solicitacao", "Data da solicitação", "date"),
                F("situacao", "Situação", "select", options=SITUACOES)]
               + endereco("coleta_", " (coleta)") + endereco("entrega_", " (entrega)"),
        list_sql="""SELECT s.num_solicitacao, s.cod_cliente, c.razao_social, s.data_solicitacao, s.situacao,
                           s.coleta_cidade || '/' || s.coleta_uf AS coleta, s.entrega_cidade || '/' || s.entrega_uf AS entrega
                      FROM solicitacao s JOIN cliente c ON c.cod_cliente = s.cod_cliente""",
        order="num_solicitacao",
        list_cols=[("num_solicitacao", "Nº"), ("razao_social", "Cliente"), ("data_solicitacao", "Data"),
                   ("situacao", "Situação"), ("coleta", "Coleta"), ("entrega", "Entrega")],
        children=[("itens", "num_solicitacao"), ("viagem_solicitacao", "num_solicitacao")],
    ),
    "itens": dict(
        table="item_carga", title="Itens de carga", singular="Item de carga",
        pk=["num_solicitacao", "num_item"], identity=False, seq=("num_item", "num_solicitacao"), weak=True,
        fields=[F("num_solicitacao", "Solicitação", "fk",
                  options="SELECT num_solicitacao, num_solicitacao || ' – ' || c.razao_social FROM solicitacao s JOIN cliente c USING (cod_cliente) ORDER BY 1"),
                F("num_item", "Nº do item", "int", required=False, help="deixe em branco para gerar o próximo número"),
                F("descricao_mercadoria", "Descrição da mercadoria"), F("peso_kg", "Peso (kg)", "number"),
                F("qtd_volumes", "Qtd. de volumes", "int")],
        list_sql="SELECT * FROM item_carga", order="num_solicitacao, num_item",
        list_cols=[("num_solicitacao", "Solicitação"), ("num_item", "Item"), ("descricao_mercadoria", "Descrição"),
                   ("peso_kg", "Peso (kg)"), ("qtd_volumes", "Volumes")],
    ),
    "viagens": dict(
        table="viagem", title="Viagens", singular="Viagem", pk=["cod_viagem"], identity=True,
        fields=[F("data_hora_saida", "Data/hora de saída", "datetime"),
                F("previsao_chegada", "Previsão de chegada", "datetime"),
                F("local_origem", "Origem"), F("local_destino", "Destino"),
                F("placa", "Veículo", "fk", options="SELECT placa, placa || ' – ' || marca || ' ' || modelo FROM veiculo ORDER BY 1"),
                F("id_motorista", "Motorista responsável", "fk", options="SELECT id_motorista, nome FROM motorista ORDER BY 2")],
        list_sql="""SELECT v.cod_viagem, v.data_hora_saida, v.previsao_chegada, v.local_origem, v.local_destino,
                           v.placa, v.id_motorista, m.nome AS motorista
                      FROM viagem v JOIN motorista m ON m.id_motorista = v.id_motorista""",
        order="cod_viagem",
        list_cols=[("cod_viagem", "Código"), ("data_hora_saida", "Saída"), ("previsao_chegada", "Prev. chegada"),
                   ("local_origem", "Origem"), ("local_destino", "Destino"), ("placa", "Veículo"),
                   ("motorista", "Motorista")],
        children=[("viagem_solicitacao", "cod_viagem"), ("ocorrencias", "cod_viagem")],
    ),
    "viagem_solicitacao": dict(
        table="viagem_solicitacao", title="Cargas por viagem", singular="Vínculo viagem × solicitação",
        pk=["cod_viagem", "num_solicitacao"], identity=False, assoc=True,
        fields=[F("cod_viagem", "Viagem", "fk",
                  options="SELECT cod_viagem, cod_viagem || ' – ' || local_origem || ' → ' || local_destino FROM viagem ORDER BY 1"),
                F("num_solicitacao", "Solicitação", "fk",
                  options="SELECT num_solicitacao, num_solicitacao || ' – ' || c.razao_social FROM solicitacao s JOIN cliente c USING (cod_cliente) ORDER BY 1"),
                F("data_carregamento", "Data de carregamento", "date"),
                F("valor_frete", "Valor do frete (R$)", "number"),
                F("previsao_entrega", "Previsão de entrega", "date")],
        list_sql="SELECT * FROM viagem_solicitacao", order="cod_viagem, num_solicitacao",
        list_cols=[("cod_viagem", "Viagem"), ("num_solicitacao", "Solicitação"),
                   ("data_carregamento", "Carregamento"), ("valor_frete", "Frete (R$)"),
                   ("previsao_entrega", "Prev. entrega")],
    ),
    "ocorrencias": dict(
        table="ocorrencia", title="Ocorrências", singular="Ocorrência",
        pk=["cod_viagem", "num_ocorrencia"], identity=False, seq=("num_ocorrencia", "cod_viagem"), weak=True,
        fields=[F("cod_viagem", "Viagem", "fk",
                  options="SELECT cod_viagem, cod_viagem || ' – ' || local_origem || ' → ' || local_destino FROM viagem ORDER BY 1"),
                F("num_ocorrencia", "Nº da ocorrência", "int", required=False,
                  help="deixe em branco para gerar o próximo número"),
                F("data_hora", "Data/hora", "datetime"), F("descricao", "Descrição"),
                F("local_ocorrencia", "Local")],
        list_sql="SELECT * FROM ocorrencia", order="cod_viagem, num_ocorrencia",
        list_cols=[("cod_viagem", "Viagem"), ("num_ocorrencia", "Nº"), ("data_hora", "Data/hora"),
                   ("descricao", "Descrição"), ("local_ocorrencia", "Local")],
    ),
}
MENU = ["clientes", "motoristas", "veiculos", "solicitacoes", "itens", "viagens", "viagem_solicitacao", "ocorrencias"]


# ---------------------------------------------------------------------------
# Banco de dados
# ---------------------------------------------------------------------------
def db():
    # prepare_threshold=None: compatível com o pooler do Supabase (modo transação), usado na Vercel
    return psycopg.connect(DATABASE_URL, row_factory=dict_row, prepare_threshold=None)


def query(sql, params=()):
    # Consultas reaproveitam uma única conexão por requisição (abrir conexão é a parte lenta)
    if "conn" not in g:
        g.conn = psycopg.connect(DATABASE_URL, row_factory=dict_row, prepare_threshold=None, autocommit=True)
    return g.conn.execute(sql, params).fetchall()


@app.teardown_appcontext
def fecha_conexao(exc):
    conn = g.pop("conn", None)
    if conn is not None:
        conn.close()


def get_entity(ent):
    cfg = ENTITIES.get(ent)
    if not cfg:
        abort(404)
    return cfg


def pk_from_args(cfg):
    vals = [request.args.get(k) for k in cfg["pk"]]
    if any(v in (None, "") for v in vals):
        abort(400)
    return vals


def pk_where(cfg):
    return " AND ".join(f"{k} = %s" for k in cfg["pk"])


def fk_options(field):
    opts = field["options"]
    if isinstance(opts, str):
        return [(str(r[list(r)[0]]), r[list(r)[1]]) for r in query(opts)]
    return [(o, o) for o in opts]


def to_input(value, kind):
    """Valor do banco -> texto para o <input>."""
    if value is None:
        return ""
    if kind == "datetime" and isinstance(value, datetime):
        return value.strftime("%Y-%m-%dT%H:%M")
    if isinstance(value, date):
        return value.isoformat()
    return str(value)


def from_form(field):
    v = request.form.get(field["name"], "").strip()
    if v == "":
        return None
    if field["name"] in ("uf", "coleta_uf", "entrega_uf", "placa"):
        v = v.upper()
    return v


def friendly_error(e):
    diag = getattr(e, "diag", None)
    msg = (diag.message_primary if diag and diag.message_primary else str(e)).strip()
    if diag and diag.constraint_name:
        msg += f" (restrição: {diag.constraint_name})"
    return msg


@app.template_filter("fmt")
def fmt(value):
    if value is None:
        return "—"
    if isinstance(value, datetime):
        return value.strftime("%d/%m/%Y %H:%M")
    if isinstance(value, date):
        return value.strftime("%d/%m/%Y")
    if isinstance(value, Decimal):
        return f"{value:,.2f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return value


@app.context_processor
def inject_menu():
    def pkargs(cfg, row):
        return {k: row[k] for k in cfg["pk"]}
    return dict(MENU=[(k, ENTITIES[k]["title"]) for k in MENU], pkargs=pkargs)


# ---------------------------------------------------------------------------
# Rotas
# ---------------------------------------------------------------------------
@app.route("/")
def home():
    counts = {k: query(f"SELECT COUNT(*) AS n FROM {ENTITIES[k]['table']}")[0]["n"] for k in MENU}
    situacoes = query("SELECT situacao, COUNT(*) AS n FROM solicitacao GROUP BY situacao ORDER BY situacao")
    fretes = query("""SELECT c.razao_social, SUM(vs.valor_frete) AS total
                        FROM cliente c JOIN solicitacao s USING (cod_cliente)
                        JOIN viagem_solicitacao vs USING (num_solicitacao)
                       GROUP BY c.razao_social ORDER BY total DESC""")
    return render_template("home.html", counts=counts, situacoes=situacoes, fretes=fretes)


@app.route("/<ent>")
def listar(ent):
    cfg = get_entity(ent)
    busca = request.args.get("q", "").strip()
    sql = f"SELECT * FROM ({cfg['list_sql']}) t"
    params = ()
    if busca:
        cols = " || ' ' || ".join(f"COALESCE(t.{c}::text, '')" for c, _ in cfg["list_cols"])
        sql += f" WHERE ({cols}) ILIKE %s"
        params = (f"%{busca}%",)
    rows = query(sql + f" ORDER BY {cfg['order']}", params)
    return render_template("lista.html", ent=ent, cfg=cfg, rows=rows, busca=busca)


@app.route("/<ent>/ver")
def detalhe(ent):
    cfg = get_entity(ent)
    pk = pk_from_args(cfg)
    rows = query(f"SELECT * FROM {cfg['table']} WHERE {pk_where(cfg)}", pk)
    if not rows:
        abort(404)
    row = rows[0]
    children = []
    for child_ent, fk in cfg.get("children", []):
        ccfg = ENTITIES[child_ent]
        crow = query(f"SELECT * FROM ({ccfg['list_sql']}) t WHERE t.{fk} = %s ORDER BY {ccfg['order']}", (row[fk],))
        children.append(dict(ent=child_ent, cfg=ccfg, fk=fk, value=row[fk], rows=crow))
    return render_template("detalhe.html", ent=ent, cfg=cfg, row=row, children=children)


@app.route("/<ent>/novo", methods=["GET", "POST"])
@app.route("/<ent>/editar", methods=["GET", "POST"], endpoint="editar")
def form(ent):
    cfg = get_entity(ent)
    editing = request.endpoint == "editar"
    pk = pk_from_args(cfg) if editing else None
    fields = cfg["fields"]

    if request.method == "POST":
        values = {f["name"]: from_form(f) for f in fields}
        try:
            with db() as conn:
                if editing:
                    cols = [f["name"] for f in fields]
                    sets = ", ".join(f"{c} = %s" for c in cols)
                    conn.execute(f"UPDATE {cfg['table']} SET {sets} WHERE {pk_where(cfg)}",
                                 [values[c] for c in cols] + pk)
                else:
                    seq = cfg.get("seq")
                    if seq and values[seq[0]] is None and values[seq[1]] is not None:
                        partial, parent = seq
                        values[partial] = conn.execute(
                            f"SELECT COALESCE(MAX({partial}), 0) + 1 AS n FROM {cfg['table']} WHERE {parent} = %s",
                            (values[parent],)).fetchone()["n"]
                    cols = [c for c in values if values[c] is not None]
                    conn.execute(
                        f"INSERT INTO {cfg['table']} ({', '.join(cols)}) VALUES ({', '.join(['%s'] * len(cols))})",
                        [values[c] for c in cols])
            flash(f"{cfg['singular']}: registro {'atualizado' if editing else 'inserido'} com sucesso.", "ok")
            return redirect(request.args.get("next") or url_for("listar", ent=ent))
        except psycopg.Error as e:
            flash("Erro do banco: " + friendly_error(e), "erro")
            current = values
    else:
        if editing:
            rows = query(f"SELECT * FROM {cfg['table']} WHERE {pk_where(cfg)}", pk)
            if not rows:
                abort(404)
            current = rows[0]
        else:
            current = {f["name"]: request.args.get(f["name"]) for f in fields}
            if "data_solicitacao" in current and not current["data_solicitacao"]:
                current["data_solicitacao"] = date.today()
            if "situacao" in current and not current["situacao"]:
                current["situacao"] = "ABERTA"

    form_fields = []
    for f in fields:
        ff = dict(f)
        ff["value"] = to_input(current.get(f["name"]), f["kind"])
        ff["readonly"] = editing and f["name"] in cfg["pk"]
        if f["kind"] in ("fk", "select"):
            ff["choices"] = fk_options(f)
        form_fields.append(ff)
    return render_template("form.html", ent=ent, cfg=cfg, fields=form_fields, editing=editing,
                           next=request.args.get("next", ""))


@app.route("/<ent>/excluir", methods=["POST"])
def excluir(ent):
    cfg = get_entity(ent)
    pk = pk_from_args(cfg)
    try:
        with db() as conn:
            n = conn.execute(f"DELETE FROM {cfg['table']} WHERE {pk_where(cfg)}", pk).rowcount
        flash(f"{cfg['singular']}: registro excluído." if n else "Registro não encontrado.", "ok" if n else "erro")
    except psycopg.Error as e:
        flash("Não foi possível excluir: " + friendly_error(e), "erro")
    return redirect(request.args.get("next") or url_for("listar", ent=ent))


if __name__ == "__main__":
    app.run(debug=True, port=5000)
