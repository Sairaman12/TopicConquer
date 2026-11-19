-- TopicConquer: Weekly Competitions (Silver/Gold/Diamond) + Attempts + Leaderboard
-- Run this in Supabase SQL Editor.

-- 0) Extensions (usually already enabled)
create extension if not exists pgcrypto;

-- 1) Tier enum
do $$ begin
  create type public.competition_tier as enum ('silver', 'gold', 'diamond');
exception
  when duplicate_object then null;
end $$;

-- 2) Competitions table (one row = one weekly competition for one subtopic + tier)
create table if not exists public.competitions (
  id uuid primary key default gen_random_uuid(),
  subtopic_id uuid not null references public.subtopics(id) on delete cascade,
  tier public.competition_tier not null,
  title text not null,
  description text,
  total_questions int not null default 20,
  duration_minutes int not null default 20,

  -- admin control
  is_active boolean not null default false,

  -- weekly window (required for "weekly only")
  start_at timestamptz not null,
  end_at timestamptz not null,

  created_at timestamptz not null default now(),

  constraint chk_comp_weekly_window check (
    end_at > start_at
    and end_at <= start_at + interval '7 days'
  )
);

create index if not exists idx_competitions_subtopic_active
on public.competitions (subtopic_id, is_active, start_at, end_at, tier);

-- 3) Attempts (one user can attempt a competition only once)
create table if not exists public.competition_attempts (
  id uuid primary key default gen_random_uuid(),
  competition_id uuid not null references public.competitions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  started_at timestamptz not null default now(),
  expires_at timestamptz not null,
  submitted_at timestamptz,
  status text not null default 'running', -- running | submitted | expired
  attempted_count int not null default 0,
  correct_count int not null default 0,
  wrong_count int not null default 0,
  score int not null default 0,
  created_at timestamptz not null default now(),
  constraint uq_user_one_attempt unique (competition_id, user_id)
);

create index if not exists idx_comp_attempts_comp
on public.competition_attempts (competition_id, score desc, submitted_at asc);

-- 4) Locked questions for an attempt (so questions never change)
create table if not exists public.competition_attempt_questions (
  attempt_id uuid not null references public.competition_attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  order_index int not null,
  primary key (attempt_id, question_id)
);
create index if not exists idx_attempt_questions_attempt
on public.competition_attempt_questions (attempt_id, order_index);

-- 5) Answers
create table if not exists public.competition_attempt_answers (
  attempt_id uuid not null references public.competition_attempts(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  selected_option text,
  is_correct boolean,
  answered_at timestamptz not null default now(),
  primary key (attempt_id, question_id)
);

-- 6) RPC: start competition attempt (locks questions + enforces single attempt)
create or replace function public.start_competition_attempt(p_competition_id uuid)
returns uuid
language plpgsql
security definer
as $$
declare
  v_attempt_id uuid;
  v_subtopic_id uuid;
  v_total int;
  v_duration int;
  v_start timestamptz;
  v_end timestamptz;
begin
  select subtopic_id, total_questions, duration_minutes, start_at, end_at
    into v_subtopic_id, v_total, v_duration, v_start, v_end
  from public.competitions
  where id = p_competition_id
    and is_active = true
    and now() >= start_at
    and now() <= end_at;

  if v_subtopic_id is null then
    raise exception 'Competition not active';
  end if;

  -- Create attempt (only once per user per competition)
  insert into public.competition_attempts (competition_id, user_id, expires_at)
  values (p_competition_id, auth.uid(), now() + make_interval(mins => v_duration))
  returning id into v_attempt_id;

  -- Lock questions (use your existing random_value column)
  insert into public.competition_attempt_questions (attempt_id, question_id, order_index)
  select v_attempt_id, q.id, row_number() over ()
  from (
    -- De-duplicate questions by (content, correct_option) so the same question
    -- doesn't appear multiple times in a single competition attempt.
    select distinct on (content, correct_option)
      id,
      random_value
    from public.questions
    where subtopics_id = v_subtopic_id
    order by content, correct_option, random_value asc
  ) q
  order by q.random_value asc
  limit v_total;

  return v_attempt_id;
exception
  when unique_violation then
    raise exception 'You can attempt this competition only once';
end;
$$;

-- 7) RPC: submit attempt (+4 correct, -1 wrong)
create or replace function public.submit_competition_attempt(p_attempt_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_correct int := 0;
  v_wrong int := 0;
  v_attempted int := 0;
  v_score int := 0;
begin
  if not exists (
    select 1 from public.competition_attempts
    where id = p_attempt_id and user_id = auth.uid()
  ) then
    raise exception 'Not allowed';
  end if;

  select
    count(*) filter (where selected_option is not null),
    count(*) filter (where is_correct = true),
    count(*) filter (where is_correct = false)
  into v_attempted, v_correct, v_wrong
  from public.competition_attempt_answers
  where attempt_id = p_attempt_id;

  v_score := (coalesce(v_correct,0) * 4) - (coalesce(v_wrong,0) * 1);

  update public.competition_attempts
  set
    attempted_count = coalesce(v_attempted,0),
    correct_count   = coalesce(v_correct,0),
    wrong_count     = coalesce(v_wrong,0),
    score           = v_score,
    submitted_at    = now(),
    status          = 'submitted'
  where id = p_attempt_id;
end;
$$;

-- 8) Server-side safety: finalize expired attempts for the current user
create or replace function public.finalize_expired_competitions()
returns int
language plpgsql
security definer
as $$
declare
  v_updated int := 0;
begin
  update public.competition_attempts
  set status = 'submitted',
      submitted_at = coalesce(submitted_at, now())
  where user_id = auth.uid()
    and status = 'running'
    and now() > expires_at;
  get diagnostics v_updated = row_count;

  -- recalc scores for finalized attempts
  update public.competition_attempts a
  set
    attempted_count = s.attempted,
    correct_count   = s.correct,
    wrong_count     = s.wrong,
    score           = (s.correct * 4) - (s.wrong * 1)
  from (
    select
      attempt_id,
      count(*) filter (where selected_option is not null) as attempted,
      count(*) filter (where is_correct = true) as correct,
      count(*) filter (where is_correct = false) as wrong
    from public.competition_attempt_answers
    group by attempt_id
  ) s
  where a.id = s.attempt_id
    and a.user_id = auth.uid()
    and a.submitted_at is not null;

  return v_updated;
end;
$$;

-- 9) RLS
alter table public.competitions enable row level security;
alter table public.competition_attempts enable row level security;
alter table public.competition_attempt_questions enable row level security;
alter table public.competition_attempt_answers enable row level security;

-- Competitions are readable by everyone (or only logged-in users). Here: logged-in users.
drop policy if exists "read competitions" on public.competitions;
create policy "read competitions" on public.competitions
for select to authenticated
using (true);

-- Attempts: only owner
drop policy if exists "read own attempts" on public.competition_attempts;
create policy "read own attempts" on public.competition_attempts
for select to authenticated
using (user_id = auth.uid());

drop policy if exists "insert own attempts" on public.competition_attempts;
create policy "insert own attempts" on public.competition_attempts
for insert to authenticated
with check (user_id = auth.uid());

drop policy if exists "update own attempts" on public.competition_attempts;
create policy "update own attempts" on public.competition_attempts
for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- Attempt questions: only owner via attempt
drop policy if exists "read own attempt questions" on public.competition_attempt_questions;
create policy "read own attempt questions" on public.competition_attempt_questions
for select to authenticated
using (
  exists (
    select 1 from public.competition_attempts a
    where a.id = attempt_id and a.user_id = auth.uid()
  )
);

-- Answers: only owner via attempt
drop policy if exists "read own answers" on public.competition_attempt_answers;
create policy "read own answers" on public.competition_attempt_answers
for select to authenticated
using (
  exists (
    select 1 from public.competition_attempts a
    where a.id = attempt_id and a.user_id = auth.uid()
  )
);

drop policy if exists "upsert own answers" on public.competition_attempt_answers;
create policy "upsert own answers" on public.competition_attempt_answers
for insert to authenticated
with check (
  exists (
    select 1 from public.competition_attempts a
    where a.id = attempt_id and a.user_id = auth.uid()
  )
);

drop policy if exists "update own answers" on public.competition_attempt_answers;
create policy "update own answers" on public.competition_attempt_answers
for update to authenticated
using (
  exists (
    select 1 from public.competition_attempts a
    where a.id = attempt_id and a.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.competition_attempts a
    where a.id = attempt_id and a.user_id = auth.uid()
  )
);
