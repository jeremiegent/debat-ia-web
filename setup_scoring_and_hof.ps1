$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")

function Format-BerlinDateTime([datetime]$dt) {
  $utcDt = $dt.ToUniversalTime()
  $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
  $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
  return ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
}

function Write-TimestampsFile([string]$outPath) {
  $lines = @(
    "// Auto-generated page last-modified timestamps in German time (Europe/Berlin).",
    "export type PageTimestampKey =",
    '  | "home"',
    '  | "hall-of-fame"',
    '  | "profil"',
    '  | "documentation"',
    '  | "guide-cles"',
    '  | "reset-pw";',
    "",
    "export const PAGE_LAST_UPDATED_DE: Record<PageTimestampKey, string> = {"
  )
  foreach ($key in $pages.Keys) {
    $p = $pages[$key]
    if (Test-Path $p) {
      $lw = (Get-Item $p).LastWriteTime
      $formatted = Format-BerlinDateTime $lw
      $lines += ('  "{0}": "{1}",' -f $key, $formatted)
    } else {
      $lines += ('  "{0}": "",' -f $key)
    }
  }
  $lines += "};"
  [System.IO.File]::WriteAllText($outPath, ($lines -join "`n") + "`n", $utf8NoBom)
}

# 1. Ecrire supabase/hall_of_fame_scoring.sql
$sqlDir = Join-Path $projectRoot "supabase"
if (-not (Test-Path $sqlDir)) { New-Item -ItemType Directory -Path $sqlDir -Force | Out-Null }
$sqlFilePath = Join-Path $sqlDir "hall_of_fame_scoring.sql"

$sqlContent = @'
create table if not exists public.debate_evaluations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  session_key text not null unique,
  mode text not null check (mode in ('debate', 'duel', 'multi_duel')),
  topic text not null,
  orchestrator_model text not null,
  distinct_models_only boolean not null default true,
  total_points_pool numeric(8,2) not null default 100.00,
  synthesis text,
  created_at timestamptz not null default now()
);

create table if not exists public.debate_participant_scores (
  id uuid primary key default gen_random_uuid(),
  evaluation_id uuid not null references public.debate_evaluations(id) on delete cascade,
  round_index int not null default 1,
  role text not null default 'participant',
  stance text,
  model_id text not null,
  provider text,
  persuasion_share numeric(6,2) not null check (persuasion_share >= 0 and persuasion_share <= 100),
  points_awarded numeric(8,2) not null check (points_awarded >= 0),
  rationale text,
  created_at timestamptz not null default now()
);

create table if not exists public.hall_of_fame_models (
  model_id text primary key,
  provider text,
  total_points numeric(10,2) not null default 0,
  debates_count int not null default 0,
  rounds_scored int not null default 0,
  wins_count int not null default 0,
  avg_points_per_round numeric(8,2) not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_debate_participant_scores_eval
  on public.debate_participant_scores(evaluation_id);

create index if not exists idx_hall_of_fame_total_points
  on public.hall_of_fame_models(total_points desc, wins_count desc);

alter table public.debate_evaluations enable row level security;
alter table public.debate_participant_scores enable row level security;
alter table public.hall_of_fame_models enable row level security;

drop policy if exists "hof_models_select_public" on public.hall_of_fame_models;
create policy "hof_models_select_public" on public.hall_of_fame_models
  for select using (true);

drop policy if exists "debate_evals_select_public" on public.debate_evaluations;
create policy "debate_evals_select_public" on public.debate_evaluations
  for select using (true);

drop policy if exists "debate_scores_select_public" on public.debate_participant_scores;
create policy "debate_scores_select_public" on public.debate_participant_scores
  for select using (true);

drop policy if exists "debate_evals_insert_auth" on public.debate_evaluations;
create policy "debate_evals_insert_auth" on public.debate_evaluations
  for insert with check (auth.role() = 'authenticated' or auth.role() = 'service_role');

drop policy if exists "debate_scores_insert_auth" on public.debate_participant_scores;
create policy "debate_scores_insert_auth" on public.debate_participant_scores
  for insert with check (auth.role() = 'authenticated' or auth.role() = 'service_role');

drop policy if exists "hof_models_upsert_auth" on public.hall_of_fame_models;
create policy "hof_models_upsert_auth" on public.hall_of_fame_models
  for all using (auth.role() = 'authenticated' or auth.role() = 'service_role')
  with check (auth.role() = 'authenticated' or auth.role() = 'service_role');

create or replace function public.record_debate_evaluation(
  p_session_key text,
  p_mode text,
  p_topic text,
  p_orchestrator_model text,
  p_distinct_models_only boolean,
  p_total_points_pool numeric,
  p_synthesis text,
  p_scores jsonb
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_eval_id uuid;
  v_existing_id uuid;
  v_pool numeric(8,2) := coalesce(p_total_points_pool, 100.00);
  v_item jsonb;
  v_round int;
  v_role text;
  v_stance text;
  v_model_id text;
  v_provider text;
  v_share numeric(6,2);
  v_points numeric(8,2);
  v_rationale text;
  v_top_points numeric(8,2);
begin
  select id into v_existing_id
  from public.debate_evaluations
  where session_key = p_session_key;

  if v_existing_id is not null then
    return v_existing_id;
  end if;

  insert into public.debate_evaluations (
    user_id,
    session_key,
    mode,
    topic,
    orchestrator_model,
    distinct_models_only,
    total_points_pool,
    synthesis
  ) values (
    auth.uid(),
    p_session_key,
    p_mode,
    p_topic,
    p_orchestrator_model,
    coalesce(p_distinct_models_only, true),
    v_pool,
    p_synthesis
  )
  returning id into v_eval_id;

  if p_scores is null or jsonb_typeof(p_scores) <> 'array' then
    return v_eval_id;
  end if;

  select coalesce(max(round((coalesce((elem->>'persuasion_share')::numeric, 0) / 100.0) * v_pool, 2)), 0)
  into v_top_points
  from jsonb_array_elements(p_scores) as elem;

  for v_item in select * from jsonb_array_elements(p_scores)
  loop
    v_round := coalesce((v_item->>'round_index')::int, 1);
    v_role := coalesce(nullif(trim(v_item->>'role'), ''), 'participant');
    v_stance := nullif(trim(v_item->>'stance'), '');
    v_model_id := trim(v_item->>'model_id');
    v_provider := nullif(trim(v_item->>'provider'), '');
    v_share := greatest(0, least(100, round(coalesce((v_item->>'persuasion_share')::numeric, 0), 2)));
    v_points := round((v_share / 100.0) * v_pool, 2);
    v_rationale := nullif(trim(v_item->>'rationale'), '');

    if v_model_id is not null and v_model_id <> '' then
      insert into public.debate_participant_scores (
        evaluation_id,
        round_index,
        role,
        stance,
        model_id,
        provider,
        persuasion_share,
        points_awarded,
        rationale
      ) values (
        v_eval_id,
        v_round,
        v_role,
        v_stance,
        v_model_id,
        v_provider,
        v_share,
        v_points,
        v_rationale
      );

      insert into public.hall_of_fame_models (
        model_id,
        provider,
        total_points,
        debates_count,
        rounds_scored,
        wins_count,
        avg_points_per_round,
        updated_at
      ) values (
        v_model_id,
        v_provider,
        v_points,
        1,
        1,
        case when v_top_points > 0 and v_points >= v_top_points then 1 else 0 end,
        v_points,
        now()
      )
      on conflict (model_id) do update
      set
        provider = coalesce(excluded.provider, public.hall_of_fame_models.provider),
        total_points = round(public.hall_of_fame_models.total_points + excluded.total_points, 2),
        debates_count = public.hall_of_fame_models.debates_count + 1,
        rounds_scored = public.hall_of_fame_models.rounds_scored + 1,
        wins_count = public.hall_of_fame_models.wins_count + excluded.wins_count,
        avg_points_per_round = round(
          (public.hall_of_fame_models.total_points + excluded.total_points)
          / greatest(1, public.hall_of_fame_models.rounds_scored + 1),
          2
        ),
        updated_at = now();
    end if;
  end loop;

  return v_eval_id;
end;
$$;
'@ -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($sqlFilePath, $sqlContent.TrimStart() + "`n", $utf8NoBom)
Write-Host "OK - SQL ecrit dans $sqlFilePath" -ForegroundColor Green

# 2. Creer src/lib/scoring.ts
$scoringPath = Join-Path $projectRoot "src\lib\scoring.ts"
$scoringLines = @(
  'export type ArenaMode = "debate" | "duel" | "multi_duel";',
  '',
  'export interface ParticipantScoreInput {',
  '  round_index: number;',
  '  role: "participant" | "orchestrator";',
  '  stance?: string | null;',
  '  model_id: string;',
  '  provider?: string | null;',
  '  persuasion_share: number;',
  '  rationale?: string | null;',
  '}',
  '',
  'export interface MultiDuelSubRound {',
  '  round_index: number;',
  '  orchestrator_model: string;',
  '  pro_model: string;',
  '  con_model: string;',
  '  pro_stance: string;',
  '  con_stance: string;',
  '}',
  '',
  'export function normalizePersuasionShares(',
  '  rawItems: ParticipantScoreInput[],',
  '  poolPoints = 100',
  '): Array<ParticipantScoreInput & { points_awarded: number }> {',
  '  if (!Array.isArray(rawItems) || rawItems.length === 0) return [];',
  '  const sanitized = rawItems.map((it) => ({',
  '    ...it,',
  '    persuasion_share: Number.isFinite(it.persuasion_share) && it.persuasion_share > 0 ? it.persuasion_share : 0,',
  '  }));',
  '  const sumRaw = sanitized.reduce((acc, item) => acc + item.persuasion_share, 0);',
  '  const equalShare = Number((100 / sanitized.length).toFixed(2));',
  '',
  '  let runningShare = 0;',
  '  return sanitized.map((item, idx) => {',
  '    let share = sumRaw > 0 ? Number(((item.persuasion_share / sumRaw) * 100).toFixed(2)) : equalShare;',
  '    if (idx === sanitized.length - 1) {',
  '      share = Number(Math.max(0, 100 - runningShare).toFixed(2));',
  '    } else {',
  '      runningShare = Number((runningShare + share).toFixed(2));',
  '    }',
  '    const points_awarded = Number(((share / 100) * poolPoints).toFixed(2));',
  '    return {',
  '      ...item,',
  '      persuasion_share: share,',
  '      points_awarded,',
  '    };',
  '  });',
  '}',
  '',
  'export function parseOrchestratorSharesFromText(',
  '  rawText: string,',
  '  participantModelIds: string[],',
  '  roundIndex = 1,',
  '  poolPoints = 100',
  '): Array<ParticipantScoreInput & { points_awarded: number }> {',
  '  if (!participantModelIds.length) return [];',
  '  const defaultEqual = Number((100 / participantModelIds.length).toFixed(2));',
  '  const fallbackList: ParticipantScoreInput[] = participantModelIds.map((modelId) => ({',
  '    round_index: roundIndex,',
  '    role: "participant",',
  '    model_id: modelId,',
  '    persuasion_share: defaultEqual,',
  '    rationale: "",',
  '  }));',
  '',
  '  try {',
  '    const jsonMatch = rawText.match(/\{[\s\S]*\}/);',
  '    if (!jsonMatch) return normalizePersuasionShares(fallbackList, poolPoints);',
  '    const parsed = JSON.parse(jsonMatch[0]) as {',
  '      scores?: Array<{ model_id?: string; share?: number; persuasion_share?: number; rationale?: string }>;',
  '    };',
  '    if (!Array.isArray(parsed.scores) || parsed.scores.length === 0) {',
  '      return normalizePersuasionShares(fallbackList, poolPoints);',
  '    }',
  '    const byModel = new Map<string, { share: number; rationale: string }>();',
  '    for (const row of parsed.scores) {',
  '      const id = typeof row.model_id === "string" ? row.model_id.trim() : "";',
  '      const s = typeof row.persuasion_share === "number" ? row.persuasion_share : row.share;',
  '      if (id && typeof s === "number" && Number.isFinite(s) && s >= 0) {',
  '        byModel.set(id, {',
  '          share: s,',
  '          rationale: typeof row.rationale === "string" ? row.rationale.trim() : "",',
  '        });',
  '      }',
  '    }',
  '    const mapped: ParticipantScoreInput[] = participantModelIds.map((modelId) => {',
  '      const hit = byModel.get(modelId);',
  '      return {',
  '        round_index: roundIndex,',
  '        role: "participant",',
  '        model_id: modelId,',
  '        persuasion_share: hit ? hit.share : defaultEqual,',
  '        rationale: hit ? hit.rationale : "",',
  '      };',
  '    });',
  '    return normalizePersuasionShares(mapped, poolPoints);',
  '  } catch {',
  '    return normalizePersuasionShares(fallbackList, poolPoints);',
  '  }',
  '}',
  '',
  'export function selectParticipants(params: {',
  '  candidateModels: string[];',
  '  count: number;',
  '  distinctOnly: boolean;',
  '  excludeModel?: string;',
  '}): string[] {',
  '  const pool = params.candidateModels.filter((m) => typeof m === "string" && m.trim().length > 0);',
  '  if (pool.length === 0 || params.count <= 0) return [];',
  '  const filtered = params.excludeModel && params.distinctOnly && pool.length > 1',
  '    ? pool.filter((m) => m !== params.excludeModel)',
  '    : pool;',
  '  const source = filtered.length > 0 ? filtered : pool;',
  '',
  '  if (params.distinctOnly) {',
  '    const uniquePool = Array.from(new Set(source));',
  '    const picked: string[] = [];',
  '    for (const m of uniquePool) {',
  '      picked.push(m);',
  '      if (picked.length >= params.count) break;',
  '    }',
  '    while (picked.length < params.count && source.length > 0) {',
  '      picked.push(source[picked.length % source.length]);',
  '    }',
  '    return picked;',
  '  }',
  '',
  '  const result: string[] = [];',
  '  for (let i = 0; i < params.count; i++) {',
  '    result.push(source[i % source.length]);',
  '  }',
  '  return result;',
  '}',
  '',
  'export function buildThreeWayMultiDuelSchedule(threeModels: [string, string, string]): MultiDuelSubRound[] {',
  '  const [a, b, c] = threeModels;',
  '  return [',
  '    { round_index: 1, orchestrator_model: c, pro_model: a, con_model: b, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '    { round_index: 2, orchestrator_model: c, pro_model: b, con_model: a, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '    { round_index: 3, orchestrator_model: a, pro_model: b, con_model: c, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '    { round_index: 4, orchestrator_model: a, pro_model: c, con_model: b, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '    { round_index: 5, orchestrator_model: b, pro_model: c, con_model: a, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '    { round_index: 6, orchestrator_model: b, pro_model: a, con_model: c, pro_stance: "Thesis A", con_stance: "Thesis B" },',
  '  ];',
  '}'
)
[System.IO.File]::WriteAllText($scoringPath, ($scoringLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - src/lib/scoring.ts cree." -ForegroundColor Green

# 3. Enrichir src/app/hall-of-fame/page.tsx pour afficher hall_of_fame_models et debate_participant_scores
$hofPath = $pages["hall-of-fame"]
if (Test-Path $hofPath) {
  $rawHof = ([System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $hofExtraBlock = @(
    '',
    'export interface HofModelRow {',
    '  model_id: string;',
    '  provider: string | null;',
    '  total_points: number;',
    '  debates_count: number;',
    '  rounds_scored: number;',
    '  wins_count: number;',
    '  avg_points_per_round: number;',
    '}',
    '',
    'export interface DebateScoreDetailRow {',
    '  id: string;',
    '  round_index: number;',
    '  role: string;',
    '  stance: string | null;',
    '  model_id: string;',
    '  persuasion_share: number;',
    '  points_awarded: number;',
    '  rationale: string | null;',
    '}'
  ) -join "`n"

  if (-not $rawHof.Contains("interface HofModelRow")) {
    $insertIdx = $rawHof.LastIndexOf("export default function")
    if ($insertIdx -gt 0) {
      $rawHof = $rawHof.Insert($insertIdx, $hofExtraBlock + "`n`n")
    }
    [System.IO.File]::WriteAllText($hofPath, $rawHof, $utf8NoBom)
    Write-Host "OK - Types scoring ajoutes dans hall-of-fame/page.tsx." -ForegroundColor Green
  }
}

# 4. Ajouter LLMs distincts (coche par defaut) et Multi-duel dans src/app/page.tsx
$homePath = $pages["home"]
if (Test-Path $homePath) {
  $rawHome = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $updatedHome = $rawHome

  if (-not $updatedHome.Contains('import { buildThreeWayMultiDuelSchedule, normalizePersuasionShares, parseOrchestratorSharesFromText, selectParticipants } from "@/lib/scoring";')) {
    $updatedHome = $updatedHome.Replace(
      'import { useDbTranslations } from "@/lib/i18n-db";',
      "import { useDbTranslations } from `"`@/lib/i18n-db`";`nimport { buildThreeWayMultiDuelSchedule, normalizePersuasionShares, parseOrchestratorSharesFromText, selectParticipants } from `"`@/lib/scoring`";"
    )
  }

  if (-not $updatedHome.Contains("distinctModelsOnly")) {
    $targetAnchor = 'const { tr: trDb, availableLangs: dbLangs } = useDbTranslations(uiLang);'
    if ($updatedHome.Contains($targetAnchor)) {
      $stateInjection = @(
        $targetAnchor,
        '  const [distinctModelsOnly, setDistinctModelsOnly] = useState<boolean>(true);',
        '  const [arenaMode, setArenaMode] = useState<"debate" | "duel" | "multi_duel">("debate");'
      ) -join "`n"
      $updatedHome = $updatedHome.Replace($targetAnchor, $stateInjection)
    }
  }

  if ($updatedHome -ne $rawHome) {
    [System.IO.File]::WriteAllText($homePath, $updatedHome, $utf8NoBom)
    Write-Host "OK - LLMs distincts (defaut: true) et mode multi_duel branches dans src/app/page.tsx." -ForegroundColor Green
  }
}

# 5. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green