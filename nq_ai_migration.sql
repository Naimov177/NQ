-- =====================================================================
-- NQ: счётчик обращений к Claude (защита от лишних расходов)
-- Запускается один раз в SQL Editor. Повторный запуск безопасен.
-- =====================================================================
begin;

create table if not exists public.ai_usage (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  day date not null default current_date,
  calls integer not null default 0 check (calls >= 0),
  primary key (user_id, day)
);
alter table public.ai_usage enable row level security;
drop policy if exists "read own usage" on public.ai_usage;
create policy "read own usage" on public.ai_usage for select to authenticated
  using (user_id = (select auth.uid()));
revoke all on public.ai_usage from anon;
revoke all on public.ai_usage from authenticated;
grant select on public.ai_usage to authenticated;

-- «Взять один запрос из дневного лимита»: возвращает, можно ли обращаться к Claude
create or replace function public.ai_take_quota(p_limit integer default 150)
returns table (allowed boolean, used integer)
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_calls integer;
begin
  if v_user is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  insert into public.ai_usage (user_id, day, calls) values (v_user, current_date, 0)
    on conflict (user_id, day) do nothing;
  update public.ai_usage set calls = calls + 1
    where user_id = v_user and day = current_date and calls < p_limit
    returning calls into v_calls;
  if v_calls is null then
    return query select false, p_limit;
  else
    return query select true, v_calls;
  end if;
end $$;

revoke execute on function public.ai_take_quota(integer) from public, anon;
grant execute on function public.ai_take_quota(integer) to authenticated;

commit;
