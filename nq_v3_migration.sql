-- =====================================================================
-- NQ: новые поля — дни недели для ежедневных и повторяющихся задач,
-- файлы проектов. Запускается один раз в SQL Editor. Повторный запуск безопасен.
-- Данные не меняются и не теряются.
-- =====================================================================
begin;

-- дни недели у ежедневных задач (1 = понедельник … 7 = воскресенье)
alter table public.habits
  add column if not exists weekdays smallint[] not null default array[1,2,3,4,5,6,7]::smallint[];
alter table public.habits drop constraint if exists habits_weekdays_check;
alter table public.habits add constraint habits_weekdays_check
  check (cardinality(weekdays) between 1 and 7 and weekdays <@ array[1,2,3,4,5,6,7]::smallint[]);

-- дни недели у повторяющихся задач (пусто = каждый день)
alter table public.tasks
  add column if not exists repeat_days smallint[];
alter table public.tasks drop constraint if exists tasks_repeat_days_check;
alter table public.tasks add constraint tasks_repeat_days_check
  check (repeat_days is null or (cardinality(repeat_days) between 1 and 7 and repeat_days <@ array[1,2,3,4,5,6,7]::smallint[]));

-- файлы проектов (названия, пути в хранилище и краткое содержание от Claude)
alter table public.projects
  add column if not exists files jsonb not null default '[]'::jsonb;
alter table public.projects drop constraint if exists projects_files_check;
alter table public.projects add constraint projects_files_check
  check (jsonb_typeof(files) = 'array' and pg_column_size(files) < 400000);

commit;
