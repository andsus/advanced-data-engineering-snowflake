use database snowflake;
use schema telemetry;
select * from events;

describe table events;


--staging events
use database staging_tasty_bytes;
create or replace schema telemetry;
create or replace event table pipeline_events;

describe table pipeline_events;

SHOW PARAMETERS LIKE 'EVENT_TABLE' IN ACCOUNT;

-- to go back default snowflake.telemetry.events   ALTER ACCOUNT UNSET EVENT_TABLE;  
ALTER ACCOUNT UNSET EVENT_TABLE;
ALTER ACCOUNT SET  EVENT_TABLE = staging_tasty_bytes.telemetry.pipeline_events;