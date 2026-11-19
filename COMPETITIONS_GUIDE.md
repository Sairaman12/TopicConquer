# Weekly Competitions Setup (Silver / Gold / Diamond)

This project already contains the Competition UI pages:

- **Subtopics page** → Trophy icon → **Competitions** (for that subtopic only)
- **Competitions page** → shows Silver/Gold/Diamond competitions that are **active now**
- **Competition Test** → fixed question set + timer → on timeout shows **Time Up** popup then auto-submits
- **Review page** → shows selected + correct answers
- **Leaderboard** → top submissions for that competition

## 1) Create database tables + functions

In Supabase **SQL Editor**, run:

- `COMPETITIONS_SETUP.sql`

This creates:

- `competitions`
- `competition_attempts`
- `competition_attempt_questions`
- `competition_attempt_answers`
- RPC functions:
  - `start_competition_attempt(p_competition_id uuid)`
  - `submit_competition_attempt(p_attempt_id uuid)`
  - `finalize_expired_competitions()`

It also enables **RLS** + adds policies.

## 2) Create weekly competitions (only for selected subtopics)

You said you want competitions only for **some subtopics**.
So just create competitions rows only for those subtopics.

Example insert (change the UUIDs + times):

```sql
insert into public.competitions (
  subtopic_id, tier, title, total_questions, duration_minutes,
  is_active, start_at, end_at
) values
(
  'SUBTOPIC_UUID_HERE',
  'silver',
  'Weekly Silver Challenge',
  20,
  20,
  true,
  '2026-03-01 18:00:00+05:30',
  '2026-03-01 21:00:00+05:30'
);
```

### Weekly only
Each competition row must have:

- `start_at`
- `end_at`

And the DB constraint enforces `end_at <= start_at + 7 days`.

For next week, create a **new row** with new start/end times.

## 3) One user can attempt only once

The DB has a unique constraint:

`unique (competition_id, user_id)`

So if a user tries again, they will see:

> You can attempt this competition only once.

## 4) Admin on/off

To disable immediately:

```sql
update public.competitions set is_active=false where id='COMP_ID';
```

Even if `is_active=true`, outside `start_at/end_at` it will not show.
