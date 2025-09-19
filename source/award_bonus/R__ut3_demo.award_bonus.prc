create or replace procedure award_bonus (emp_id number, sales_amt number) as
--https://docs.oracle.com/database/sql-developer-4.2/RPTUG/sql-developer-unit-testing.htm#RPTUG45065
  l_rows_updated number;
  comm_missing  exception;
begin
  -- Optimized: Single UPDATE statement that checks commission_pct and updates salary
  update employees_test
    set salary = nvl(salary,0) + sales_amt * commission_pct
    where employee_id = emp_id
      and commission_pct is not null;
  
  l_rows_updated := sql%rowcount;
  
  if l_rows_updated = 0 then
    -- Check if employee exists but has null commission
    select count(*) into l_rows_updated
      from employees_test 
      where employee_id = emp_id and commission_pct is null;
    
    if l_rows_updated > 0 then
      raise comm_missing;
    end if;
  end if;
end;
/
