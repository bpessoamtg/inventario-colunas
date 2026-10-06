-- =====================================================
-- INVENTÁRIO DE COLUNAS
-- Correr uma vez no SQL Editor do Supabase (projeto mtg1-picking),
-- e a seguir seed_ean_julho2026.sql.
--
-- A etiqueta das colunas é um GS1-128:
--   (240) nº de ordem   (01) GTIN do material   (10) lote
-- O GTIN identifica o material SAP (1 GTIN = 1 material, confirmado nas
-- 980 leituras de julho/2026), por isso a associação é feita por GTIN e não
-- pelo código completo — a mesma coluna produzida noutra ordem continua a ser
-- reconhecida.
-- =====================================================

-- Uma linha por inventário (ex.: "Inventário 10/2026").
create table if not exists inv_sessoes (
  id            text primary key,
  nome          text not null,
  estado        text not null default 'aberta' check (estado in ('aberta','fechada')),
  criado_em     timestamptz not null default now(),
  criado_por    text,
  fechado_em    timestamptz
);

-- GTIN (AI 01) -> material SAP.
-- usa_lote: só os materiais genéricos (CI000000G, CIC00000G) guardam o lote
-- da etiqueta; os restantes ficam sempre com lote "EI", como no SAP.
create table if not exists inv_ean_material (
  gtin            text primary key,
  material        text not null,
  descricao       text,
  usa_lote        boolean not null default false,
  origem          text,                      -- 'PDA 07/2026', 'operador', 'escritório', ...
  atualizado_em   timestamptz not null default now(),
  atualizado_por  text
);

-- Cada leitura feita na app. O id é gerado no telemóvel para a leitura poder
-- ser guardada sem rede e enviada mais tarde sem duplicar.
create table if not exists inv_leituras (
  id           uuid primary key,
  sessao_id    text not null references inv_sessoes(id) on delete cascade,
  tipo         text not null default 'leitura' check (tipo in ('leitura','fiada')),
  ean          text,          -- código lido, sem parênteses nem separadores (igual ao PDA)
  ordem        text,          -- AI 240
  gtin         text,          -- AI 01
  lote         text,          -- lote a usar no inventário (AI 10 ou 'EI')
  material     text,          -- material no momento da leitura (null = EAN desconhecido)
  descricao    text,
  qtd          numeric not null default 1,
  operador     text,
  lido_em      timestamptz not null default now(),
  criado_em    timestamptz not null default now()
);

create index if not exists idx_inv_leituras_sessao on inv_leituras(sessao_id, lido_em desc);
create index if not exists idx_inv_leituras_gtin   on inv_leituras(gtin);

alter table inv_sessoes      enable row level security;
alter table inv_ean_material enable row level security;
alter table inv_leituras     enable row level security;

drop policy if exists "allow_all_inv_sessoes" on inv_sessoes;
create policy "allow_all_inv_sessoes" on inv_sessoes for all using (true) with check (true);
drop policy if exists "allow_all_inv_ean_material" on inv_ean_material;
create policy "allow_all_inv_ean_material" on inv_ean_material for all using (true) with check (true);
drop policy if exists "allow_all_inv_leituras" on inv_leituras;
create policy "allow_all_inv_leituras" on inv_leituras for all using (true) with check (true);
