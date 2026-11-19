-- Enable Row Level Security (RLS) and basic policies for TopicConquer
-- Run this in Supabase SQL Editor.

-- 1) Enable RLS on user-owned tables
alter table public.user_profiles enable row level security;
alter table public.user_questions_history enable row level security;
alter table public.test_results enable row level security;
alter table public.topic_mastery enable row level security;

-- 2) Policies: user_profiles (id == auth.uid())
drop policy if exists "Users can read own profile" on public.user_profiles;
drop policy if exists "Users can insert own profile" on public.user_profiles;
drop policy if exists "Users can update own profile" on public.user_profiles;

create policy "Users can read own profile"
on public.user_profiles
for select
using (id = auth.uid());

create policy "Users can insert own profile"
on public.user_profiles
for insert
with check (id = auth.uid());

create policy "Users can update own profile"
on public.user_profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

-- 3) Policies: user_questions_history (user_id == auth.uid())
drop policy if exists "Users can read own history" on public.user_questions_history;
drop policy if exists "Users can insert own history" on public.user_questions_history;

create policy "Users can read own history"
on public.user_questions_history
for select
using (user_id = auth.uid());

create policy "Users can insert own history"
on public.user_questions_history
for insert
with check (user_id = auth.uid());

-- Optional: prevent editing/deleting history rows from client
revoke update, delete on table public.user_questions_history from anon, authenticated;

-- 4) Policies: test_results (assumes column user_id exists)
-- If your test_results table uses a different column name, update below.
--
drop policy if exists "Users can read own test results" on public.test_results;
drop policy if exists "Users can insert own test results" on public.test_results;

create policy "Users can read own test results"
on public.test_results
for select
using (user_id = auth.uid());

create policy "Users can insert own test results"
on public.test_results
for insert
with check (user_id = auth.uid());

-- 5) Policies: topic_mastery (assumes column user_id exists)
drop policy if exists "Users can read own mastery" on public.topic_mastery;
drop policy if exists "Users can upsert own mastery" on public.topic_mastery;

create policy "Users can read own mastery"
on public.topic_mastery
for select
using (user_id = auth.uid());

create policy "Users can upsert own mastery"
on public.topic_mastery
for insert
with check (user_id = auth.uid());

-- Note: tables like exams/chapters/topics/subtopics/questions are public content.
-- Keep RLS disabled or add read-only policies as needed.
