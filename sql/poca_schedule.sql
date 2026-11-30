-- 진단 시작일·마감일 (날짜만, 한국 시간 기준)
-- 실행 순서: poca_setup.sql 이후. Supabase SQL Editor(POCA 프로젝트)에 붙여넣고 Run.
-- 시작일이 오늘 이후면 아직 응답을 받지 않고, 마감일이 지나면 응답을 받지 않습니다.
-- 날짜가 없는 기존 진단은 지금과 똑같이 동작합니다.

create or replace function public.poca_submit(p_code text, p_key uuid, p_data jsonb)
returns boolean
language plpgsql security definer
set search_path = public
as $$
declare
  v_info jsonb;
  v_today date := (now() at time zone 'Asia/Seoul')::date;
begin
  select info into v_info from public.poca_orgs where code = upper(trim(p_code));
  if v_info is null then return false; end if;
  if coalesce((v_info ->> 'open')::boolean, true) = false then return false; end if;
  if coalesce(v_info ->> 'startDate', '') <> '' and (v_info ->> 'startDate')::date > v_today then return false; end if;
  if coalesce(v_info ->> 'endDate', '') <> '' and (v_info ->> 'endDate')::date < v_today then return false; end if;
  if length(p_data::text) > 30000 then return false; end if;
  insert into public.poca_responses (org_code, respondent_key, data)
  values (upper(trim(p_code)), p_key, p_data)
  on conflict (org_code, respondent_key)
  do update set data = excluded.data, updated_at = now();
  return true;
end;
$$;

revoke execute on function public.poca_submit(text, uuid, jsonb) from public;
grant execute on function public.poca_submit(text, uuid, jsonb) to anon, authenticated;
