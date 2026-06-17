with tb1 as (SELECT user_id,
                    signup_datetime,
                    promo_signup_flag,
             REPLACE(REPLACE(SPLIT_PART(TRIM(signup_datetime),' ', 1),'.','-'),'/','-') AS date_new
FROM cohort_users_raw), 
tb2 as (
select *,
       SPLIT_PART(date_new,'-',1) as s_day,
       SPLIT_PART(date_new,'-',2) as s_month,
       SPLIT_PART(date_new,'-',3) as s_year
from tb1),
users_tb as (
select user_id,
       signup_datetime,
       promo_signup_flag,
       s_year,
       to_date(case 
	   when LENGTH(s_year)=2 then  concat (s_day,'-',s_month,'-20', s_year)
	   when LENGTH(s_year)=4 then concat(s_day,'-',s_month,'-',s_year)
end, 'DD-MM-YYYY') as signup_date_clean
from tb2),
tb11 as (SELECT user_id,
                     event_type,
                     event_datetime,
                     REPLACE(REPLACE(SPLIT_PART(TRIM(event_datetime),' ', 1),'.','-'),'/','-') AS date_new
FROM project.cohort_events_raw), 
tb22 as (
select *,
       SPLIT_PART(date_new,'-',1) as e_day,
       SPLIT_PART(date_new,'-',2) as e_month,
       SPLIT_PART(date_new,'-',3) as e_year
from tb11),
events_tb as (
select user_id,
       event_type,
       event_datetime,
       e_year,
       to_date(case 
	   when LENGTH(e_year)=2 then  concat (e_day,'-',e_month,'-20', e_year)
	   when LENGTH(e_year)=4 then concat(e_day,'-',e_month,'-',e_year)
end, 'DD-MM-YYYY') as event_date_clean
from tb22),
union_tb as (select event_type,
        signup_datetime,
        event_datetime,
        promo_signup_flag,
        event_date_clean,
       u.user_id,
       to_date(TO_CHAR(event_date_clean, 'YYYY-MM'),'YYYY-MM') as event_cohort_month,
       to_date(TO_CHAR(signup_date_clean, 'YYYY-MM'),'YYYY-MM') as signup_cohort_month,
       case  
       when s_year like '%26' then TO_CHAR(event_date_clean, 'MM')::numeric-TO_CHAR(signup_date_clean, 'MM')::numeric + 12
       when s_year like '%25' and e_year like '%25' then TO_CHAR(event_date_clean, 'MM')::numeric-TO_CHAR(signup_date_clean, 'MM')::numeric 
       when s_year like '%25' and e_year like '%26' then TO_CHAR(event_date_clean, 'MM')::numeric-TO_CHAR(signup_date_clean, 'MM')::numeric + 12
       end  as month_offset
from users_tb u
left join events_tb e on u.user_id = e.user_id
WHERE event_type IS NOT NULL
  AND event_type <> ''
  and event_type != 'test_event'
  and signup_datetime IS NOT NULL
  AND signup_datetime <> ''
  and event_datetime IS NOT NULL
  AND event_datetime <> '')
select promo_signup_flag,
       signup_cohort_month,
       month_offset,
       COUNT(DISTINCT user_id) AS users_total
from union_tb
WHERE event_date_clean >= '2025-01-01'
  AND event_date_clean <  '2025-07-01'
group by promo_signup_flag, signup_cohort_month, month_offset
order by promo_signup_flag, signup_cohort_month, month_offset
;



