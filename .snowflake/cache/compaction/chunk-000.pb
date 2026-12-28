
Œ
*module-1/hamburg_weather/streamlits/app.pyÛ# Import Python packages
import streamlit as st
import altair as alt
from snowflake.snowpark.context import get_active_session
import pandas as pd
from snowflake.snowpark.functions import col

# Get the current credentials
session = get_active_session()

env = "STAGING"
# env = "PROD"

st.title('Weather and Sales Trends for Hamburg, Germany')

# Load the view and create a pandas dataframe 
hamburg_weather = session.table(f"{env}_TASTY_BYTES.HARMONIZED.WEATHER_HAMBURG").select(
    col("DATE"),
    col("DAILY_SALES"),
    col("AVG_TEMPERATURE_FAHRENHEIT"),
    col("AVG_PRECIPITATION_INCHES"),
    col("MAX_WIND_SPEED_100M_MPH")
).to_pandas()

hamburg_weather_long = hamburg_weather.melt('DATE', var_name='Measure', value_name='Value')

# Map column names to desired legend titles
hamburg_weather_long['Measure'] = hamburg_weather_long['Measure'].replace({
    'DAILY_SALES': 'Daily Sales ($)',
    'AVG_TEMPERATURE_FAHRENHEIT': 'Avg Temperature (¬∞F)',
    'AVG_PRECIPITATION_INCHES': 'Avg Precipitation (in)',
    'MAX_WIND_SPEED_100M_MPH': 'Max Wind Speed (mph)'
})

# Create the Altair chart
chart = alt.Chart(hamburg_weather_long).mark_line(point=True).encode(
    x=alt.X('DATE:T', title='Date'),
    y=alt.Y('Value:Q', title='Values'),
    color=alt.Color('Measure:N', title='Legend', scale=alt.Scale(
        range=['#29B5E8', '#FF6F61', '#0072CE', '#FFC300']
    )),
    tooltip=['DATE:T', 'Measure:N', 'Value:Q']
).interactive().properties(
    width=700,
    height=400,
    title='Daily Sales, Temperature, Precipitation, and Wind Speed in Hamburg'
).configure_title(
    fontSize=20,
    font='Arial'
).configure_axis(
    grid=True
).configure_view(
    strokeWidth=0
)

# Display the chart in the Streamlit app
st.altair_chart(chart, use_container_width=True)*
æ´«Ÿ 31e6a7f025b2eb064ddd515a10c0bc1d
≠
	README.mdÛ## Advanced Data Engineering with Snowflake

#### How to use this repo throughout the course:

To successfully follow along with the instructor during the course, you'll need to make use of the code in this repo. To follow along, you can either:

* Keep the URL to this repo handy, so that you can easily find and use any code referenced by the instructor during the course

* Clone the repo to your local computing environment (required)

> **Note:** There are a couple of exercises that make use of Snowflake's command line interface, Snowflake CLI. To successfully follow along during those exercises, you'll need to have the repo cloned to your local computing environment, so that the Snowflake CLI can make use of files and code within this repo.

#### How to clone the repo to your local computing environment:

1. Fork the repo to create a copy associated with your GitHub Account: https://github.com/Snowflake-Labs/advanced-data-engineering-snowflake/fork

2. Clone your fork:

```bash
git clone https://github.com/<your-GitHub-user-name>/modern-data-engineering-snowflake.git
```

Where `<your-GitHub-user-name>` is replaced by your GitHub user name. This workflow is covered in the course.

You can then open the repo in your preferred code editor. Throughout the course, the instructor will use Visual Studio Code as the code editor.

#### How to navigate this repo

All of the code that you need to successfully complete the course is within this repo. Each folder in this repo corresponds to a module in the online course.

* **module-1** ‚Äì Corresponds to "Module 1: DevOps with Snowflake" in the course.

* **module-2** ‚Äì Corresponds to "Module 2: Observability with Snowflake" in the course.

The course instructor will also be sure to reference the exact folder and name of the file to use throughout the course, so that you can follow along.

#### Reporting issues or errata

If you encounter technical issues with this code as you complete the course (i.e. typos, missing code, broken links, etc.), please report those issues in the course through Coursera. Ensure the issue contains sufficient detail so that it can be properly addressed.
*
æ´«Ÿ eba55d1025046a917273a227ce4ccf26
†
.snowflake/settings.json◊{
  "notebookSettings": {
    "idleAutoShutdownTimeSeconds": 900,
    "externalAccessIntegrations": [],
    "serviceDefaults": {
      "runtime": "V3-CPU-PY3.12",
      "runtimeImage": "",
      "computePool": "SYSTEM_COMPUTE_POOL_CPU",
      "idleTimeoutSec": 86400,
      "externalAccessIntegrations": [],
      "artifactRepositories": [
        "SNOWFLAKE.SNOWPARK.PYPI_SHARED_REPOSITORY"
      ],
      "isGpuRuntime": false,
      "pythonVersion": "3.12"
    }
  }
}*
íÎ∆Ÿ 0595d7ee3b011d7e4d9a2e0ad9321c3f
ı
cleanup.sqlπUSE ROLE accountadmin;
USE WAREHOUSE compute_wh;

USE DATABASE tasty_bytes;
DROP VIEW tasty_bytes.harmonized.daily_weather_v;

DROP VIEW tasty_bytes.harmonized.windspeed_hamburg;

DROP FUNCTION tasty_bytes.analytics.fahrenheit_to_celsius();

DROP FUNCTION tasty_bytes.analytics.inch_to_millimeter();

DROP VIEW tasty_bytes.harmonized.weather_hamburg;

DROP VIEW tasty_bytes.analytics.daily_city_metrics_v;

DROP STREAM tasty_bytes.raw_pos.order_header_stream ON TABLE tasty_bytes.raw_pos.order_header;

DROP PROCEDURE tasty_bytes.raw_pos.process_order_headers_stream();*
æ´«Ÿ a7600bb522314fd7f60218ff28088fa8
Œ
module-1/api_integration.sqlÅUSE ROLE accountadmin;
CREATE DATABASE course_repo;
USE SCHEMA public;

-- Create credentials
CREATE OR REPLACE SECRET course_repo.public.github_pat
  TYPE = password
  USERNAME = 'andsus'
  PASSWORD = 'github_pat_...';

-- Create the API integration
CREATE OR REPLACE API INTEGRATION github_api_integration
  API_PROVIDER = git_https_api
  API_ALLOWED_PREFIXES = ('https://github.com/andsus') -- URL to your GitHub profile
  ALLOWED_AUTHENTICATION_SECRETS = (course_repo.public.github_pat)
  ENABLED = TRUE;

-- Create the git repository object
CREATE OR REPLACE GIT REPOSITORY course_repo.public.advanced_data_engineering_snowflake
  API_INTEGRATION = github_api_integration
  ORIGIN = 'https://github.com/andsus/advanced-data-engineering-snowflake.git' -- Replace with your forked repo URL
  GIT_CREDENTIALS = course_repo.public.github_pat;

-- List the git repositories
SHOW GIT REPOSITORIES;
*
æ´«Ÿ 43ca7811625a1dc9bb1c9a5304b1649c
©@
;module-1/hamburg_weather/pipeline/data/load_tasty_bytes.sqlΩ?USE ROLE accountadmin;


/*--
database, schema and warehouse creation
--*/


-- create tasty_bytes database
CREATE OR ALTER DATABASE {{env}}_tasty_bytes;


-- create raw_pos schema
CREATE OR ALTER SCHEMA {{env}}_tasty_bytes.raw_pos;


-- create raw_customer schema
CREATE OR ALTER SCHEMA {{env}}_tasty_bytes.raw_customer;


-- create harmonized schema
CREATE OR ALTER SCHEMA {{env}}_tasty_bytes.harmonized;


-- create analytics schema
CREATE OR ALTER SCHEMA {{env}}_tasty_bytes.analytics;


-- create warehouse for ingestion
CREATE OR REPLACE WAREHOUSE demo_build_wh
   WAREHOUSE_SIZE = 'xlarge'
   WAREHOUSE_TYPE = 'standard'
   AUTO_SUSPEND = 60
   AUTO_RESUME = TRUE
   INITIALLY_SUSPENDED = TRUE;


/*--
file format and stage creation
--*/


CREATE OR ALTER FILE FORMAT {{env}}_tasty_bytes.public.csv_ff
type = 'csv';


CREATE OR REPLACE STAGE {{env}}_tasty_bytes.public.s3load
url = 's3://sfquickstarts/tasty-bytes-builder-education/'
file_format = {{env}}_tasty_bytes.public.csv_ff;


/*--
raw zone table build
--*/


-- country table build

-- todo: complete table build
CREATE TABLE {{env}}_tasty_bytes.raw_pos.country
(
   country_id NUMBER(18,0),
   country VARCHAR(16777216),
   iso_currency VARCHAR(3),
   iso_country VARCHAR(2),
   city VARCHAR(16777216),
   city_population VARCHAR(16777216),
   city_id NUMBER(19,0)
);


-- franchise table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.franchise
(
   franchise_id NUMBER(38,0),
   first_name VARCHAR(16777216),
   last_name VARCHAR(16777216),
   city VARCHAR(16777216),
   country VARCHAR(16777216),
   e_mail VARCHAR(16777216),
   phone_number VARCHAR(16777216)
);


-- location table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.location
(
   location_id NUMBER(19,0),
   placekey VARCHAR(16777216),
   location VARCHAR(16777216),
   city VARCHAR(16777216),
   region VARCHAR(16777216),
   iso_country_code VARCHAR(16777216),
   country VARCHAR(16777216)
);


-- menu table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.menu
(
   menu_id NUMBER(19,0),
   menu_type_id NUMBER(38,0),
   menu_type VARCHAR(16777216),
   truck_brand_name VARCHAR(16777216),
   menu_item_id NUMBER(38,0),
   menu_item_name VARCHAR(16777216),
   item_category VARCHAR(16777216),
   item_subcategory VARCHAR(16777216),
   cost_of_goods_usd NUMBER(38,4),
   sale_price_usd NUMBER(38,4),
   menu_item_health_metrics_obj VARIANT
);


-- truck table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.truck
(
   truck_id NUMBER(38,0),
   menu_type_id NUMBER(38,0),
   primary_city VARCHAR(16777216),
   region VARCHAR(16777216),
   iso_region VARCHAR(16777216),
   country VARCHAR(16777216),
   iso_country_code VARCHAR(16777216),
   franchise_flag NUMBER(38,0),
   year NUMBER(38,0),
   make VARCHAR(16777216),
   model VARCHAR(16777216),
   ev_flag NUMBER(38,0),
   franchise_id NUMBER(38,0),
   truck_opening_date DATE
);


-- order_header table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.order_header
(
   order_id NUMBER(38,0),
   truck_id NUMBER(38,0),
   location_id FLOAT,
   customer_id NUMBER(38,0),
   discount_id VARCHAR(16777216),
   shift_id NUMBER(38,0),
   shift_start_time TIME(9),
   shift_end_time TIME(9),
   order_channel VARCHAR(16777216),
   order_ts TIMESTAMP_NTZ(9),
   served_ts VARCHAR(16777216),
   order_currency VARCHAR(3),
   order_amount NUMBER(38,4),
   order_tax_amount VARCHAR(16777216),
   order_discount_amount VARCHAR(16777216),
   order_total NUMBER(38,4)
);


-- order_detail table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_pos.order_detail
(
   order_detail_id NUMBER(38,0),
   order_id NUMBER(38,0),
   menu_item_id NUMBER(38,0),
   discount_id VARCHAR(16777216),
   line_number NUMBER(38,0),
   quantity NUMBER(5,0),
   unit_price NUMBER(38,4),
   price NUMBER(38,4),
   order_item_discount_amount VARCHAR(16777216)
);


-- customer loyalty table build
CREATE OR ALTER TABLE {{env}}_tasty_bytes.raw_customer.customer_loyalty
(
   customer_id NUMBER(38,0),
   first_name VARCHAR(16777216),
   last_name VARCHAR(16777216),
   city VARCHAR(16777216),
   country VARCHAR(16777216),
   postal_code VARCHAR(16777216),
   preferred_language VARCHAR(16777216),
   gender VARCHAR(16777216),
   favourite_brand VARCHAR(16777216),
   marital_status VARCHAR(16777216),
   children_count VARCHAR(16777216),
   sign_up_date DATE,
   birthday_date DATE,
   e_mail VARCHAR(16777216),
   phone_number VARCHAR(16777216)
);


/*--
harmonized view creation
--*/


-- orders_v view
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.harmonized.orders_v
   AS
SELECT
   oh.order_id,
   oh.truck_id,
   oh.order_ts,
   od.order_detail_id,
   od.line_number,
   m.truck_brand_name,
   m.menu_type,
   t.primary_city,
   t.region,
   t.country,
   t.franchise_flag,
   t.franchise_id,
   f.first_name AS franchisee_first_name,
   f.last_name AS franchisee_last_name,
   l.location_id,
   cl.customer_id,
   cl.first_name,
   cl.last_name,
   cl.e_mail,
   cl.phone_number,
   cl.children_count,
   cl.gender,
   cl.marital_status,
   od.menu_item_id,
   m.menu_item_name,
   od.quantity,
   od.unit_price,
   od.price,
   oh.order_amount,
   oh.order_tax_amount,
   oh.order_discount_amount,
   oh.order_total
FROM {{env}}_tasty_bytes.raw_pos.order_detail od
JOIN {{env}}_tasty_bytes.raw_pos.order_header oh
   ON od.order_id = oh.order_id
JOIN {{env}}_tasty_bytes.raw_pos.truck t
   ON oh.truck_id = t.truck_id
JOIN {{env}}_tasty_bytes.raw_pos.menu m
   ON od.menu_item_id = m.menu_item_id
JOIN {{env}}_tasty_bytes.raw_pos.franchise f
   ON t.franchise_id = f.franchise_id
JOIN {{env}}_tasty_bytes.raw_pos.location l
   ON oh.location_id = l.location_id
LEFT JOIN {{env}}_tasty_bytes.raw_customer.customer_loyalty cl
   ON oh.customer_id = cl.customer_id;


-- loyalty_metrics_v view
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.harmonized.customer_loyalty_metrics_v
   AS
SELECT
   cl.customer_id,
   cl.city,
   cl.country,
   cl.first_name,
   cl.last_name,
   cl.phone_number,
   cl.e_mail,
   SUM(oh.order_total) AS total_sales,
   ARRAY_AGG(DISTINCT oh.location_id) AS visited_location_ids_array
FROM {{env}}_tasty_bytes.raw_customer.customer_loyalty cl
JOIN {{env}}_tasty_bytes.raw_pos.order_header oh
ON cl.customer_id = oh.customer_id
GROUP BY cl.customer_id, cl.city, cl.country, cl.first_name,
cl.last_name, cl.phone_number, cl.e_mail;


/*--
analytics view creation
--*/


-- orders_v view
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.analytics.orders_v
COMMENT = 'Tasty Bytes Order Detail View'
   AS
SELECT DATE(o.order_ts) AS date, * FROM {{env}}_tasty_bytes.harmonized.orders_v o;


-- customer_loyalty_metrics_v view
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.analytics.customer_loyalty_metrics_v
COMMENT = 'Tasty Bytes Customer Loyalty Member Metrics View'
   AS
SELECT * FROM {{env}}_tasty_bytes.harmonized.customer_loyalty_metrics_v;


/*--
raw zone table load
--*/


USE WAREHOUSE demo_build_wh;


-- country table load
COPY INTO {{env}}_tasty_bytes.raw_pos.country
(
   country_id,
   country,
   iso_currency,
   iso_country,
   city_id,
   city,
   city_population
)
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/country/;


-- franchise table load
COPY INTO {{env}}_tasty_bytes.raw_pos.franchise
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/franchise/;


-- location table load
COPY INTO {{env}}_tasty_bytes.raw_pos.location
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/location/;


-- menu table load
COPY INTO {{env}}_tasty_bytes.raw_pos.menu
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/menu/;


-- truck table load
COPY INTO {{env}}_tasty_bytes.raw_pos.truck
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/truck/;


-- customer_loyalty table load
COPY INTO {{env}}_tasty_bytes.raw_customer.customer_loyalty
FROM @{{env}}_tasty_bytes.public.s3load/raw_customer/customer_loyalty/;


-- order_header table load
COPY INTO {{env}}_tasty_bytes.raw_pos.order_header
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/subset_order_header/;


-- order_detail table load
COPY INTO {{env}}_tasty_bytes.raw_pos.order_detail
FROM @{{env}}_tasty_bytes.public.s3load/raw_pos/subset_order_detail/;*
æ´«Ÿ 266e240e25c07355d73aa962142fdcca
†
Bmodule-1/hamburg_weather/pipeline/objects/database/tasty_bytes.sql.CREATE OR ALTER DATABASE {{env}}_tasty_bytes;
*
æ´«Ÿ 60213987e5feec590e02bf5c22e1b79e
°
Mmodule-1/hamburg_weather/pipeline/objects/functions/fahrenheit_to_celsius.sql£CREATE OR ALTER FUNCTION {{env}}_tasty_bytes.analytics.fahrenheit_to_celsius(temp_f NUMBER(35,4))
  RETURNS NUMBER(35,4)
  AS
  $$
    (temp_f - 32) * (5/9)
  $$
;*
æ´«Ÿ ae158a35fa48987b0618704f536ef9bc
ê
Jmodule-1/hamburg_weather/pipeline/objects/functions/inch_to_millimeter.sqlïCREATE OR ALTER FUNCTION {{env}}_tasty_bytes.analytics.inch_to_millimeter(inch NUMBER(35,4))
  RETURNS NUMBER(35,4)
  AS
  $$
    inch * 25.4
  $$
;
*
æ´«Ÿ 5d1c66d1d934a086cc3f6dc152850e4d
÷
Qmodule-1/hamburg_weather/pipeline/objects/sprocs/process_order_headers_stream.sql‘-- Create the stored procedure, define its logic with Snowpark for Python, write sales to raw_pos.daily_sales_hamburg_t
CREATE OR REPLACE PROCEDURE {{env}}_tasty_bytes.raw_pos.process_order_headers_stream()
  RETURNS STRING
  LANGUAGE PYTHON
  RUNTIME_VERSION = '3.10'
  HANDLER ='process_order_headers_stream'
  PACKAGES = ('snowflake-snowpark-python')
AS
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session

def process_order_headers_stream(session: Session) -> float:
    # Query the stream
    recent_orders = session.table("order_header_stream").filter(F.col("METADATA$ACTION") == "INSERT")
    
    # Look up location of the orders in the stream using the LOCATIONS table
    locations = session.table("location")
    hamburg_orders = recent_orders.join(
        locations,
        recent_orders["LOCATION_ID"] == locations["LOCATION_ID"]
    ).filter(
        (locations["CITY"] == "Hamburg") &
        (locations["COUNTRY"] == "Germany")
    )
    
    # Calculate the sum of sales in Hamburg
    total_sales = hamburg_orders.group_by(F.date_trunc('DAY', F.col("ORDER_TS"))).agg(
        F.coalesce(F.sum("ORDER_TOTAL"), F.lit(0)).alias("total_sales")
    )
    
    # Select the columns with proper aliases and convert to date type
    daily_sales = total_sales.select(
        F.col("DATE_TRUNC('DAY', ORDER_TS)").cast("DATE").alias("DATE"),
        F.col("total_sales")
    )
    
    # Write the results to the DAILY_SALES_HAMBURG_T table
    total_sales.write.mode("append").save_as_table("raw_pos.daily_sales_hamburg_t")
    
    # Return a message indicating the operation was successful
    return "Daily sales for Hamburg, Germany have been successfully written to raw_pos.daily_sales_hamburg_t"
$$;
*
æ´«Ÿ 52ace442ade41f167dee85b221fc8c36
Ì
Bmodule-1/hamburg_weather/pipeline/objects/streams/order_header.sql{CREATE OR REPLACE STREAM {{env}}_tasty_bytes.raw_pos.order_header_stream ON TABLE {{env}}_tasty_bytes.raw_pos.order_header;*
æ´«Ÿ e724adc64aaa3aadee8dee250004a8b1
‘
Hmodule-1/hamburg_weather/pipeline/objects/tables/daily_sales_hamburg.sql€CREATE OR REPLACE DYNAMIC TABLE {{env}}_tasty_bytes.raw_pos.daily_sales_hamburg
WAREHOUSE = 'COMPUTE_WH'
TARGET_LAG = '1 minute'
AS
SELECT
    CAST(oh.ORDER_TS AS DATE) AS date,
    COALESCE(SUM(oh.ORDER_TOTAL), 0) AS total_sales
FROM
    {{env}}_tasty_bytes.raw_pos.order_header oh
JOIN
    {{env}}_tasty_bytes.raw_pos.location loc
ON
    oh.LOCATION_ID = loc.LOCATION_ID
WHERE
    loc.CITY = 'Hamburg'
    AND loc.COUNTRY = 'Germany'
GROUP BY
    CAST(oh.ORDER_TS AS DATE);*
æ´«Ÿ d3e312fe6d58d54c5a5df00a80752d1c
€
9module-1/hamburg_weather/pipeline/objects/views/views.sqlÒ-- Create view that adds weather data for cities where Tasty Bytes operates
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.harmonized.daily_weather_v
COMMENT = 'Weather Source Daily History filtered to Tasty Bytes supported Cities'
    AS
SELECT
    hd.*,
    TO_VARCHAR(hd.date_valid_std, 'YYYY-MM') AS yyyy_mm,
    pc.city_name AS city,
    c.country AS country_desc
FROM THE_WEATHER_NETWORK_FOR_BUSINESS_FROSTBYTE.onpoint_id.history_day hd
JOIN THE_WEATHER_NETWORK_FOR_BUSINESS_FROSTBYTE.onpoint_id.postal_codes pc
    ON pc.postal_code = hd.postal_code
    AND pc.country = hd.country
JOIN {{env}}_tasty_bytes.raw_pos.country c
    ON c.iso_country = hd.country
    AND c.city = hd.city_name;

-- Apply UDFs and confirm successful execution
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.harmonized.weather_hamburg
AS
SELECT
    fd.date_valid_std AS date,
    fd.city_name,
    fd.country_desc,
    ZEROIFNULL(SUM(odv.price)) AS daily_sales,
    ROUND(AVG(fd.avg_temperature_air_2m_f),2) AS avg_temperature_fahrenheit,
    ROUND(AVG(analytics.fahrenheit_to_celsius(fd.avg_temperature_air_2m_f)),2) AS avg_temperature_celsius,
    ROUND(AVG(fd.tot_precipitation_in),2) AS avg_precipitation_inches,
    ROUND(AVG(analytics.inch_to_millimeter(fd.tot_precipitation_in)),2) AS avg_precipitation_millimeters,
    MAX(fd.max_wind_speed_100m_mph) AS max_wind_speed_100m_mph
FROM harmonized.daily_weather_v fd
LEFT JOIN harmonized.orders_v odv
    ON fd.date_valid_std = DATE(odv.order_ts)
    AND fd.city_name = odv.primary_city
    AND fd.country_desc = odv.country
WHERE 1=1
    AND fd.country_desc = 'Germany'
    AND fd.city = 'Hamburg'
    AND fd.yyyy_mm = '2022-02'
GROUP BY fd.date_valid_std, fd.city_name, fd.country_desc
ORDER BY fd.date_valid_std ASC;

-- Expand tracking to all cities and deploy view with this new information
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.analytics.daily_city_metrics_v
COMMENT = 'Daily Weather Metrics and Orders Data'
AS
SELECT
    fd.date_valid_std AS date,
    fd.city_name,
    fd.country_desc,
    ZEROIFNULL(SUM(odv.price)) AS daily_sales,
    ROUND(AVG(fd.avg_temperature_air_2m_f),2) AS avg_temperature_fahrenheit,
    ROUND(AVG({{env}}_tasty_bytes.analytics.fahrenheit_to_celsius(fd.avg_temperature_air_2m_f)),2) AS avg_temperature_celsius,
    ROUND(AVG(fd.tot_precipitation_in),2) AS avg_precipitation_inches,
    ROUND(AVG({{env}}_tasty_bytes.analytics.inch_to_millimeter(fd.tot_precipitation_in)),2) AS avg_precipitation_millimeters,
    MAX(fd.max_wind_speed_100m_mph) AS max_wind_speed_100m_mph
FROM {{env}}_tasty_bytes.harmonized.daily_weather_v fd
LEFT JOIN {{env}}_tasty_bytes.harmonized.orders_v odv
    ON fd.date_valid_std = DATE(odv.order_ts)
    AND fd.city_name = odv.primary_city
    AND fd.country_desc = odv.country
GROUP BY fd.date_valid_std, fd.city_name, fd.country_desc;

-- Create a view that tracks windspeed for Hamburg, Germany
CREATE OR REPLACE VIEW {{env}}_tasty_bytes.harmonized.windspeed_hamburg
    AS
SELECT
    dw.country_desc,
    dw.city_name,
    dw.date_valid_std,
    MAX(dw.max_wind_speed_100m_mph) AS max_wind_speed_100m_mph
FROM harmonized.daily_weather_v dw
WHERE 1=1
    AND dw.country_desc IN ('Germany')
    AND dw.city_name = 'Hamburg'
GROUP BY dw.country_desc, dw.city_name, dw.date_valid_std
ORDER BY dw.date_valid_std DESC;
*
æ´«Ÿ 2e4f8d683b008d342de5cbc888edcad9
å
module-2/alert.sql…USE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA public;

CREATE TABLE staging_tasty_bytes.telemetry.data_quality_alerts (
  alert_time TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  alert_name VARCHAR,
  severity VARCHAR,
  message VARCHAR,
  record_count INTEGER
);

-- Create a serverless alert with a schedule:

  
  SCHEDULE = 
  IF (EXISTS (
    SELECT * FROM STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER 
    WHERE (ORDER_AMOUNT IS NULL OR ORDER_TOTAL IS NULL) 
    AND ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP())
  ))
  THEN 
    BEGIN
      -- Insert a record into the table
      INSERT INTO staging_tasty_bytes.telemetry.data_quality_alerts
      (alert_name, severity, message, record_count)
      SELECT 
        'ORDER_HEADER_NULL_VALUES', 
        'ERROR', 
        'Data quality issue detected: missing amount or total values', 
        COUNT(*)
      FROM STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER 
      WHERE (ORDER_AMOUNT IS NULL OR ORDER_TOTAL IS NULL) 
      AND ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP());
        
      -- Call stored procedure for notification:
      
    END;

-- Check alert status
SHOW ALERTS LIKE 'order_data_quality_alert';

-- Start the alert
ALTER ALERT order_data_quality_alert RESUME;

-- Execute the alert:


-- Insert dummy data with missing ORDER_AMOUNT or ORDER_TOTAL
INSERT INTO STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER (
    ORDER_ID,
    TRUCK_ID,
    LOCATION_ID,
    CUSTOMER_ID,
    DISCOUNT_ID,
    SHIFT_ID,
    SHIFT_START_TIME,
    SHIFT_END_TIME,
    ORDER_CHANNEL,
    ORDER_TS,
    SERVED_TS,
    ORDER_CURRENCY,
    ORDER_AMOUNT,  -- Missing value (NULL)
    ORDER_TAX_AMOUNT,
    ORDER_DISCOUNT_AMOUNT,
    ORDER_TOTAL
) VALUES 
-- Record with missing ORDER_AMOUNT
(2001, 55, 142, 6001, NULL, 401, '09:00:00', '17:00:00', 'POS', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', NULL, '2.50', '0.00', 30.45),

-- Record with missing ORDER_TOTAL
(2002, 55, 142, 6002, 'PROMO25', 401, '09:00:00', '17:00:00', 'MOBILE', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', 24.95, '2.25', '6.24', NULL),

-- Record with both ORDER_AMOUNT and ORDER_TOTAL missing
(2003, 56, 143, 6003, NULL, 402, '10:00:00', '18:00:00', 'WEB', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', NULL, '1.88', '0.00', NULL);

-- Check for alerts in data_quality_alerts table
USE DATABASE staging_tasty_bytes;
USE SCHEMA TELEMETRY;
SELECT * FROM data_quality_alerts;

-- Suspend the alert
ALTER ALERT order_data_quality_alert SUSPEND;
*
æ´«Ÿ 528aea2e92a8dc137449d8f1bee72eee
É&
module-2/notification.sqlπ%USE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA public;

-- Create an email integration 

TYPE = 
ENABLED = TRUE
ALLOWED_RECIPIENTS = ('ADD EMAIL ADDRESS');  -- Update the recipient's email here

CREATE OR REPLACE PROCEDURE
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.10'
PACKAGES = ('snowflake-snowpark-python')
HANDLER = 'notify_data_quality_team'
AS 
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session
from datetime import datetime

def notify_data_quality_team(session: Session) -> str:
    # Query the records with NULL values
    records = session.table("STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER") \
                            .filter((F.col("ORDER_AMOUNT").is_null()) | (F.col("ORDER_TOTAL").is_null())) \
                            .filter("ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP())") \
                            .select(
                                F.col("ORDER_ID"),
                                F.col("TRUCK_ID"),
                                F.col("LOCATION_ID"),
                                F.col("ORDER_TS"),
                                F.col("ORDER_AMOUNT"),
                                F.col("ORDER_TOTAL")
                            )
    
    # Get a count of the problematic records
    record_count = records.count()
    
    if record_count == 0:
        return "No data quality issues found"

    # Convert the DataFrame to pandas for HTML formatting
    records_pd = records.to_pandas()
    
    # Convert the DataFrame to an HTML table with styling
    html_table = records_pd.to_html(index=False, classes='styled-table', na_rep='NULL')

    # Define the email content
    email_content = f"""
    <html>
    <head>
        <style>
            body {{
                font-family: Arial, sans-serif;
            }}
            h2 {{
                color: #FF4500;
            }}
            .alert-box {{
                background-color: #FFF0F0;
                border-left: 5px solid #FF4500;
                padding: 10px 15px;
                margin-bottom: 20px;
            }}
            .styled-table {{
                border-collapse: collapse;
                margin: 25px 0;
                font-size: 0.9em;
                font-family: 'Trebuchet MS', 'Lucida Sans Unicode', 'Lucida Grande', 'Lucida Sans', Arial, sans-serif;
                min-width: 400px;
                border-radius: 5px 5px 0 0;
                overflow: hidden;
                box-shadow: 0 0 20px rgba(0, 0, 0, 0.15);
            }}
            .styled-table thead tr {{
                background-color: #FF4500;
                color: #ffffff;
                text-align: left;
                font-weight: bold;
            }}
            .styled-table th,
            .styled-table td {{
                padding: 12px 15px;
            }}
            .styled-table tbody tr {{
                border-bottom: 1px solid #dddddd;
            }}
            .styled-table tbody tr:nth-of-type(even) {{
                background-color: #f3f3f3;
            }}
            .null-value {{
                color: #FF4500;
                font-weight: bold;
            }}
            .styled-table tbody tr:last-of-type {{
                border-bottom: 2px solid #FF4500;
            }}
        </style>
    </head>
    <body>
        <h2>‚ö†Ô∏è NULL values detected: ORDER_AMOUNT, ORDER_TOTAL </h2>
        <div class="alert-box">
            <p><strong>Alert Time:</strong> {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p><strong>Issue:</strong> {record_count} order(s) found with missing ORDER_AMOUNT or ORDER_TOTAL values in the past 6 hours</p>
        </div>
        <p>The following orders have NULL values that require attention:</p>
        {html_table}
        <p><i>Please investigate these records and update the missing values as soon as possible. NULL financial values can impact revenue reporting and analytics.</i></p>
    </body>
    </html>
    """
    
    # Send the email:
    session.call("",
                 "",
                 "ADD EMAIL ADDRESS",
                 f"ALERT: {record_count} orders with NULL values detected",
                 email_content,
                 "text/html")
    
    # Return a success message with the count of problematic records
    return f"Data quality alert sent successfully. {record_count} records reported."
$$;

-- Run the alert:

-- Check alert status
SHOW ALERTS LIKE 'order_data_quality_alert';

-- Start the alert
ALTER ALERT order_data_quality_alert RESUME;

-- Execute the alert, go check your email
EXECUTE ALERT order_data_quality_alert;

-- Suspend the alert after confirming email receipt
ALTER ALERT order_data_quality_alert SUSPEND;

-- Drop the alert
DROP ALERT order_data_quality_alert;*
æ´«Ÿ 20745ddb75c6f1f0e6fdf3506eb0140b
ù
%module-2/solutions/solution_alert.sql«USE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA public;

CREATE TABLE staging_tasty_bytes.telemetry.data_quality_alerts (
  alert_time TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  alert_name VARCHAR,
  severity VARCHAR,
  message VARCHAR,
  record_count INTEGER
);

-- Create a serverless alert with a schedule
CREATE OR REPLACE ALERT order_data_quality_alert
  SCHEDULE = '30 MINUTE'
  IF (EXISTS (
    SELECT * FROM STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER 
    WHERE (ORDER_AMOUNT IS NULL OR ORDER_TOTAL IS NULL) 
    AND ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP())
  ))
  THEN 
    BEGIN
      -- Insert a record into the table
      INSERT INTO staging_tasty_bytes.telemetry.data_quality_alerts
      (alert_name, severity, message, record_count)
      SELECT 
        'ORDER_HEADER_NULL_VALUES', 
        'ERROR', 
        'Data quality issue detected: missing amount or total values', 
        COUNT(*)
      FROM STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER 
      WHERE (ORDER_AMOUNT IS NULL OR ORDER_TOTAL IS NULL) 
      AND ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP());
        
      -- Call stored procedure for notification
      -- CALL notify_data_quality_team();
    END;

-- Check alert status
SHOW ALERTS LIKE 'order_data_quality_alert';

-- Start the alert
ALTER ALERT order_data_quality_alert RESUME;

-- Execute the alert
EXECUTE ALERT order_data_quality_alert;

-- Insert dummy data with missing ORDER_AMOUNT or ORDER_TOTAL
INSERT INTO STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER (
    ORDER_ID,
    TRUCK_ID,
    LOCATION_ID,
    CUSTOMER_ID,
    DISCOUNT_ID,
    SHIFT_ID,
    SHIFT_START_TIME,
    SHIFT_END_TIME,
    ORDER_CHANNEL,
    ORDER_TS,
    SERVED_TS,
    ORDER_CURRENCY,
    ORDER_AMOUNT,  -- Missing value (NULL)
    ORDER_TAX_AMOUNT,
    ORDER_DISCOUNT_AMOUNT,
    ORDER_TOTAL
) VALUES 
-- Record with missing ORDER_AMOUNT
(2001, 55, 142, 6001, NULL, 401, '09:00:00', '17:00:00', 'POS', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', NULL, '2.50', '0.00', 30.45),

-- Record with missing ORDER_TOTAL
(2002, 55, 142, 6002, 'PROMO25', 401, '09:00:00', '17:00:00', 'MOBILE', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', 24.95, '2.25', '6.24', NULL),

-- Record with both ORDER_AMOUNT and ORDER_TOTAL missing
(2003, 56, 143, 6003, NULL, 402, '10:00:00', '18:00:00', 'WEB', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'USD', NULL, '1.88', '0.00', NULL);

-- Check for alerts in data_quality_alerts table
USE DATABASE staging_tasty_bytes;
USE SCHEMA TELEMETRY;
SELECT * FROM data_quality_alerts;

-- Suspend the alert
ALTER ALERT order_data_quality_alert SUSPEND;*
æ´«Ÿ 03d2d91400ca1f0bf44d8fa07865a666
∫'
,module-2/solutions/solution_notification.sql›&USE ROLE accountadmin;

USE DATABASE staging_tasty_bytes;
USE SCHEMA public;

-- Create an email integration 
CREATE OR REPLACE NOTIFICATION INTEGRATION email_notification_int
TYPE = EMAIL
ENABLED = TRUE
ALLOWED_RECIPIENTS = ('ADD EMAIL ADDRESS');  -- Update the recipient's email here

CREATE OR REPLACE PROCEDURE staging_tasty_bytes.raw_pos.notify_data_quality_team()
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.10'
PACKAGES = ('snowflake-snowpark-python')
HANDLER = 'notify_data_quality_team'
AS 
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session
from datetime import datetime

def notify_data_quality_team(session: Session) -> str:
    # Query the records with NULL values
    records = session.table("STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER") \
                            .filter((F.col("ORDER_AMOUNT").is_null()) | (F.col("ORDER_TOTAL").is_null())) \
                            .filter("ORDER_TS > DATEADD(hour, -6, CURRENT_TIMESTAMP())") \
                            .select(
                                F.col("ORDER_ID"),
                                F.col("TRUCK_ID"),
                                F.col("LOCATION_ID"),
                                F.col("ORDER_TS"),
                                F.col("ORDER_AMOUNT"),
                                F.col("ORDER_TOTAL")
                            )
    
    # Get a count of the problematic records
    record_count = records.count()
    
    if record_count == 0:
        return "No data quality issues found"

    # Convert the DataFrame to pandas for HTML formatting
    records_pd = records.to_pandas()
    
    # Convert the DataFrame to an HTML table with styling
    html_table = records_pd.to_html(index=False, classes='styled-table', na_rep='NULL')

    # Define the email content
    email_content = f"""
    <html>
    <head>
        <style>
            body {{
                font-family: Arial, sans-serif;
            }}
            h2 {{
                color: #FF4500;
            }}
            .alert-box {{
                background-color: #FFF0F0;
                border-left: 5px solid #FF4500;
                padding: 10px 15px;
                margin-bottom: 20px;
            }}
            .styled-table {{
                border-collapse: collapse;
                margin: 25px 0;
                font-size: 0.9em;
                font-family: 'Trebuchet MS', 'Lucida Sans Unicode', 'Lucida Grande', 'Lucida Sans', Arial, sans-serif;
                min-width: 400px;
                border-radius: 5px 5px 0 0;
                overflow: hidden;
                box-shadow: 0 0 20px rgba(0, 0, 0, 0.15);
            }}
            .styled-table thead tr {{
                background-color: #FF4500;
                color: #ffffff;
                text-align: left;
                font-weight: bold;
            }}
            .styled-table th,
            .styled-table td {{
                padding: 12px 15px;
            }}
            .styled-table tbody tr {{
                border-bottom: 1px solid #dddddd;
            }}
            .styled-table tbody tr:nth-of-type(even) {{
                background-color: #f3f3f3;
            }}
            .null-value {{
                color: #FF4500;
                font-weight: bold;
            }}
            .styled-table tbody tr:last-of-type {{
                border-bottom: 2px solid #FF4500;
            }}
        </style>
    </head>
    <body>
        <h2>‚ö†Ô∏è NULL values detected: ORDER_AMOUNT, ORDER_TOTAL </h2>
        <div class="alert-box">
            <p><strong>Alert Time:</strong> {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p><strong>Issue:</strong> {record_count} order(s) found with missing ORDER_AMOUNT or ORDER_TOTAL values in the past 6 hours</p>
        </div>
        <p>The following orders have NULL values that require attention:</p>
        {html_table}
        <p><i>Please investigate these records and update the missing values as soon as possible. NULL financial values can impact revenue reporting and analytics.</i></p>
    </body>
    </html>
    """
    
    # Send the email
    session.call("system$send_email",
                 "email_notification_int",
                 "ADD EMAIL ADDRESS",
                 f"ALERT: {record_count} orders with NULL values detected",
                 email_content,
                 "text/html")
    
    # Return a success message with the count of problematic records
    return f"Data quality alert sent successfully. {record_count} records reported."
$$;

-- Run the alert:

-- Check alert status
SHOW ALERTS LIKE 'order_data_quality_alert';

-- Start the alert
ALTER ALERT order_data_quality_alert RESUME;

-- Execute the alert, go check your email
EXECUTE ALERT order_data_quality_alert;

-- Suspend the alert after confirming email receipt
ALTER ALERT order_data_quality_alert SUSPEND;

-- Drop the alert
DROP ALERT order_data_quality_alert;*
æ´«Ÿ 4289364150fda7c88c7fbe166e8e3c6d
˙$
*module-2/solutions/solution_sproc_logs.sqlü$USE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA raw_pos;

-- Set account-level logging
ALTER ACCOUNT SET LOG_LEVEL = 'INFO';

-- Configure traces:


-- Create the stored procedure, define its logic with Snowpark for Python, write sales to raw_pos.daily_sales_hamburg_t
CREATE OR REPLACE PROCEDURE staging_tasty_bytes.raw_pos.process_order_headers_stream()
  RETURNS STRING
  LANGUAGE PYTHON
  RUNTIME_VERSION = '3.10'
  HANDLER ='process_order_headers_stream'
  PACKAGES = ('snowflake-snowpark-python')
AS
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session
import logging
from snowflake import telemetry
import uuid

def process_order_headers_stream(session: Session) -> float:
# Set up basic logging
    logger = logging.getLogger('order_headers_stream_sproc')

    # Generate trace ID for this execution
    trace_id = str(uuid.uuid4())
    
    # Log procedure start
    logger.info("Starting process_order_headers_stream procedure")

    # Set initial span attributes for the entire procedure:

    telemetry.set_span_attribute("trace_id", trace_id)
    
    try:
        # Begin stream query span:


        # Query the stream
        logger.info("Querying order_header_stream for new records")
        recent_orders = session.table("order_header_stream").filter(F.col("METADATA$ACTION") == "INSERT")

        # Record query completion event:

        # Begin location filtering span
        telemetry.set_span_attribute("process_step", "filter_locations")
        telemetry.add_event("filter_begin", {"description": "Filtering for Hamburg, Germany"})
        
        # Look up location of the orders in the stream using the LOCATIONS table
        logger.info("Filtering orders for Hamburg, Germany")
        locations = session.table("location")
        hamburg_orders = recent_orders.join(
            locations,
            recent_orders["LOCATION_ID"] == locations["LOCATION_ID"]
        ).filter(
            (locations["CITY"] == "Hamburg") &
            (locations["COUNTRY"] == "Germany")
        )
        
        # Log the count of filtered records
        hamburg_count = hamburg_orders.count()
        logger.info(f"Found {hamburg_count} orders from Hamburg")
        
        '''
        # Calculate the sum of sales in Hamburg
        logger.info("Calculating daily sales aggregates")
        total_sales = hamburg_orders.group_by(F.date_trunc('DAY', F.col("ORDER_TS"))).agg(
            F.coalesce(F.sum("ORDER_TOTAL"), F.lit(0)).alias("total_sales")
        )
        
        # Select the columns with proper aliases and convert to date type
        daily_sales = total_sales.select(
            F.date_trunc('DAY', F.col("ORDER_TS")).cast("DATE").alias("DATE"),
            F.col("total_sales")
        )
        
        # Write the results to the DAILY_SALES_HAMBURG_T table
        logger.info("Writing results to raw_pos.daily_sales_hamburg_t")
        daily_sales.write.mode("append").save_as_table("raw_pos.daily_sales_hamburg_t")
        '''
        # Log successful completion
        logger.info("Procedure completed successfully")
        return "Daily sales for Hamburg, Germany have been successfully written to raw_pos.daily_sales_hamburg_t"
    
    except Exception as e:
        # Log any errors that occur
        logger.error(f"Error processing orders: {str(e)}")
        raise
$$;

-- Insert dummy data into ORDER_HEADER table
INSERT INTO STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER (
    ORDER_ID,
    TRUCK_ID,
    LOCATION_ID,
    CUSTOMER_ID,
    DISCOUNT_ID,
    SHIFT_ID,
    SHIFT_START_TIME,
    SHIFT_END_TIME,
    ORDER_CHANNEL,
    ORDER_TS,
    SERVED_TS,
    ORDER_CURRENCY,
    ORDER_AMOUNT,
    ORDER_TAX_AMOUNT,
    ORDER_DISCOUNT_AMOUNT,
    ORDER_TOTAL
) VALUES 
-- Hamburg Order 1
(1001, 42, 137, 5001, NULL, 301, '08:00:00', '16:00:00', 'POS', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'EUR', 25.50, '3.83', '0.00', 29.33),

-- Hamburg Order 2
(1002, 42, 137, 5002, 'SUMMER10', 301, '08:00:00', '16:00:00', 'MOBILE', 
 DATEADD(hour, -1, CURRENT_TIMESTAMP()), DATEADD(minute, -45, CURRENT_TIMESTAMP()), 'EUR', 42.75, '6.41', '4.28', 44.88),

-- Hamburg Order 3
(1003, 43, 137, 5003, NULL, 302, '10:00:00', '18:00:00', 'POS', 
 DATEADD(hour, -3, CURRENT_TIMESTAMP()), DATEADD(hour, -3, CURRENT_TIMESTAMP()), 'EUR', 18.20, '2.73', '0.00', 20.93);
 
CALL staging_tasty_bytes.raw_pos.process_order_headers_stream();

USE DATABASE staging_tasty_bytes;
USE SCHEMA TELEMETRY;

SELECT * FROM pipeline_events;

SELECT * FROM pipeline_events WHERE record_type = 'LOG';
SELECT * FROM pipeline_events WHERE record_type ILIKE '%SPAN%';

*
æ´«Ÿ 33280cc46e0f455d257814428340f805
º6
,module-2/solutions/solution_sproc_traces.sqlﬂ5USE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA raw_pos;

-- Set account-level logging
ALTER ACCOUNT SET LOG_LEVEL = 'INFO';

-- Configure traces
ALTER SESSION SET TRACE_LEVEL = ALWAYS;
CREATE OR REPLACE PROCEDURE staging_tasty_bytes.raw_pos.process_order_headers_stream()
  RETURNS STRING
  LANGUAGE PYTHON
  RUNTIME_VERSION = '3.10'
  HANDLER ='process_order_headers_stream'
  PACKAGES = ('snowflake-snowpark-python', 'snowflake-telemetry-python')
AS
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session
import logging
from snowflake import telemetry
import uuid

def process_order_headers_stream(session: Session) -> float:
    # Set up basic logging
    logger = logging.getLogger('order_headers_stream_sproc')
    
    # Generate trace ID for this execution
    trace_id = str(uuid.uuid4())
    
    # Log procedure start
    logger.info("Starting process_order_headers_stream procedure")
    
    # Set initial span attributes for the entire procedure
    telemetry.set_span_attribute("procedure", "process_order_headers_stream")
    telemetry.set_span_attribute("trace_id", trace_id)
    
    try:
        # Begin stream query span
        telemetry.set_span_attribute("process_step", "query_stream")
        telemetry.add_event("query_begin", {"description": "Starting to query order_header_stream"})
        
        # Query the stream
        logger.info("Querying order_header_stream for new records")
        recent_orders = session.table("order_header_stream").filter(F.col("METADATA$ACTION") == "INSERT")
        
        # Record query completion event
        telemetry.add_event("query_complete", {"description": "Completed query of order_header_stream"})
        
        # Begin location filtering span
        telemetry.set_span_attribute("process_step", "filter_locations")
        telemetry.add_event("filter_begin", {"description": "Filtering for Hamburg, Germany"})
        
        # Look up location of the orders in the stream using the LOCATIONS table
        logger.info("Filtering orders for Hamburg, Germany")
        locations = session.table("location")
        hamburg_orders = recent_orders.join(
            locations,
            recent_orders["LOCATION_ID"] == locations["LOCATION_ID"]
        ).filter(
            (locations["CITY"] == "Hamburg") &
            (locations["COUNTRY"] == "Germany")
        )
        
        # Log the count of filtered records
        hamburg_count = hamburg_orders.count()
        logger.info(f"Found {hamburg_count} orders from Hamburg")
        
        # Record filtering metrics as span attributes
        telemetry.set_span_attribute("hamburg_order_count", hamburg_count)
        telemetry.add_event("filter_complete", {
            "description": "Completed Hamburg filtering",
            "order_count": hamburg_count
        })
        
        # Begin aggregation span
        telemetry.set_span_attribute("process_step", "aggregate_sales")
        telemetry.add_event("aggregation_begin", {"description": "Calculating daily sales aggregates"})
        
        # Calculate the sum of sales in Hamburg
        logger.info("Calculating daily sales aggregates")
        total_sales = hamburg_orders.group_by(F.date_trunc('DAY', F.col("ORDER_TS"))).agg(
            F.coalesce(F.sum("ORDER_TOTAL"), F.lit(0)).alias("total_sales")
        )
        
        # Select the columns with proper aliases and convert to date type
        daily_sales = total_sales.select(
            F.date_trunc('DAY', F.col("ORDER_TS")).cast("DATE").alias("DATE"),
            F.col("total_sales")
        )
        
        # Record completion of aggregation
        days_processed = daily_sales.count()
        telemetry.set_span_attribute("days_processed", days_processed)
        telemetry.add_event("aggregation_complete", {
            "description": "Completed daily sales aggregation",
            "days_processed": days_processed
        })
        
        # Begin table write span
        telemetry.set_span_attribute("process_step", "write_table")
        telemetry.add_event("write_begin", {"description": "Writing to daily_sales_hamburg_t"})
        
        # Write the results to the DAILY_SALES_HAMBURG_T table
        logger.info("Writing results to raw_pos.daily_sales_hamburg_t")
        daily_sales.write.mode("append").save_as_table("raw_pos.daily_sales_hamburg_t")
        
        # Record completion of table write
        telemetry.add_event("write_complete", {"description": "Successfully wrote to daily_sales_hamburg_t"})
        
        # Record procedure completion
        telemetry.set_span_attribute("process_step", "complete")
        telemetry.add_event("procedure_complete", {
            "description": "Procedure completed successfully",
            "hamburg_order_count": hamburg_count,
            "days_processed": days_processed
        })
        
        # Log successful completion
        logger.info("Procedure completed successfully")
        return f"Daily sales for Hamburg, Germany have been successfully written to raw_pos.daily_sales_hamburg_t. Processed {hamburg_count} orders across {days_processed} days."
    
    except Exception as e:
        # Record error in trace
        error_msg = str(e)
        telemetry.set_span_attribute("error", True)
        telemetry.set_span_attribute("error_message", error_msg)
        telemetry.add_event("procedure_error", {
            "description": "Error occurred during procedure execution",
            "error_message": error_msg
        })
        
        # Log any errors that occur
        logger.error(f"Error processing orders: {error_msg}")
        raise
$$;

-- Insert dummy data into ORDER_HEADER table
INSERT INTO STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER (
    ORDER_ID,
    TRUCK_ID,
    LOCATION_ID,
    CUSTOMER_ID,
    DISCOUNT_ID,
    SHIFT_ID,
    SHIFT_START_TIME,
    SHIFT_END_TIME,
    ORDER_CHANNEL,
    ORDER_TS,
    SERVED_TS,
    ORDER_CURRENCY,
    ORDER_AMOUNT,
    ORDER_TAX_AMOUNT,
    ORDER_DISCOUNT_AMOUNT,
    ORDER_TOTAL
) VALUES 
-- Hamburg Order 1
(1001, 42, 137, 5001, NULL, 301, '08:00:00', '16:00:00', 'POS', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'EUR', 25.50, '3.83', '0.00', 29.33),

-- Hamburg Order 2
(1002, 42, 137, 5002, 'SUMMER10', 301, '08:00:00', '16:00:00', 'MOBILE', 
 DATEADD(hour, -1, CURRENT_TIMESTAMP()), DATEADD(minute, -45, CURRENT_TIMESTAMP()), 'EUR', 42.75, '6.41', '4.28', 44.88),

-- Hamburg Order 3
(1003, 43, 137, 5003, NULL, 302, '10:00:00', '18:00:00', 'POS', 
 DATEADD(hour, -3, CURRENT_TIMESTAMP()), DATEADD(hour, -3, CURRENT_TIMESTAMP()), 'EUR', 18.20, '2.73', '0.00', 20.93);
 
CALL staging_tasty_bytes.raw_pos.process_order_headers_stream();

USE DATABASE staging_tasty_bytes;
USE SCHEMA TELEMETRY;

SELECT * FROM pipeline_events;

SELECT * FROM pipeline_events WHERE record_type ILIKE '%SPAN%';
*
æ´«Ÿ 38e20a2a4cde4ebbdd96dfe0ddd65b45
¸
module-2/sproc.sqlπUSE ROLE accountadmin;
USE DATABASE staging_tasty_bytes;
USE SCHEMA raw_pos;

-- Configure logging level:

-- Create the stored procedure, define its logic with Snowpark for Python, write sales to raw_pos.daily_sales_hamburg_t
CREATE OR REPLACE PROCEDURE staging_tasty_bytes.raw_pos.process_order_headers_stream()
  RETURNS STRING
  LANGUAGE PYTHON
  RUNTIME_VERSION = '3.10'
  HANDLER ='process_order_headers_stream'
  PACKAGES = ('snowflake-snowpark-python')
AS
$$
import snowflake.snowpark.functions as F
from snowflake.snowpark import Session
import logging

def process_order_headers_stream(session: Session) -> float:
    logger = logging.getLogger('order_headers_stream_sproc')
    
    # Log procedure start:
    
    
    try:
        # Query the stream
        logger.info("Querying order_header_stream for new records")
        recent_orders = session.table("order_header_stream").filter(F.col("METADATA$ACTION") == "INSERT")
        
        # Look up location of the orders in the stream using the LOCATIONS table
        logger.info("Filtering orders for Hamburg, Germany")
        locations = session.table("location")
        hamburg_orders = recent_orders.join(
            locations,
            recent_orders["LOCATION_ID"] == locations["LOCATION_ID"]
        ).filter(
            (locations["CITY"] == "Hamburg") &
            (locations["COUNTRY"] == "Germany")
        )
        
        # Log the count of filtered records:
        hamburg_count = hamburg_orders.count()
        
        
        '''
        # Calculate the sum of sales in Hamburg
        logger.info("Calculating daily sales aggregates")
        total_sales = hamburg_orders.group_by(F.date_trunc('DAY', F.col("ORDER_TS"))).agg(
            F.coalesce(F.sum("ORDER_TOTAL"), F.lit(0)).alias("total_sales")
        )
        
        # Select the columns with proper aliases and convert to date type
        daily_sales = total_sales.select(
            F.date_trunc('DAY', F.col("ORDER_TS")).cast("DATE").alias("DATE"),
            F.col("total_sales")
        )
        
        # Write the results to the DAILY_SALES_HAMBURG_T table
        logger.info("Writing results to raw_pos.daily_sales_hamburg_t")
        daily_sales.write.mode("append").save_as_table("raw_pos.daily_sales_hamburg_t")
        '''
        # Log successful completion:
        
        return "Daily sales for Hamburg, Germany have been successfully written to raw_pos.daily_sales_hamburg_t"
    
    except Exception as e:
        # Log any errors that occur
        logger.error(f"Error processing orders: {str(e)}")
        raise
$$;

CALL staging_tasty_bytes.raw_pos.process_order_headers_stream();

USE DATABASE staging_tasty_bytes;
USE SCHEMA TELEMETRY;
SELECT * FROM pipeline_events;

-- Insert dummy data into ORDER_HEADER table
INSERT INTO STAGING_TASTY_BYTES.RAW_POS.ORDER_HEADER (
    ORDER_ID,
    TRUCK_ID,
    LOCATION_ID,
    CUSTOMER_ID,
    DISCOUNT_ID,
    SHIFT_ID,
    SHIFT_START_TIME,
    SHIFT_END_TIME,
    ORDER_CHANNEL,
    ORDER_TS,
    SERVED_TS,
    ORDER_CURRENCY,
    ORDER_AMOUNT,
    ORDER_TAX_AMOUNT,
    ORDER_DISCOUNT_AMOUNT,
    ORDER_TOTAL
) VALUES 
-- Hamburg Order 1
(1001, 42, 137, 5001, NULL, 301, '08:00:00', '16:00:00', 'POS', 
 CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'EUR', 25.50, '3.83', '0.00', 29.33),

-- Hamburg Order 2
(1002, 42, 137, 5002, 'SUMMER10', 301, '08:00:00', '16:00:00', 'MOBILE', 
 DATEADD(hour, -1, CURRENT_TIMESTAMP()), DATEADD(minute, -45, CURRENT_TIMESTAMP()), 'EUR', 42.75, '6.41', '4.28', 44.88),

-- Hamburg Order 3
(1003, 43, 137, 5003, NULL, 302, '10:00:00', '18:00:00', 'POS', 
 DATEADD(hour, -3, CURRENT_TIMESTAMP()), DATEADD(hour, -3, CURRENT_TIMESTAMP()), 'EUR', 18.20, '2.73', '0.00', 20.93);
 
CALL staging_tasty_bytes.raw_pos.process_order_headers_stream();

SELECT * FROM pipeline_events;

SELECT * FROM pipeline_events WHERE record_type = 'LOG';
*
æ´«Ÿ acd7a092b5c47607db67eb4e657cc6f0
í	
2module-1/hamburg_weather/notebooks/debugging.ipynbØ{
 "cells": [
  {
   "cell_type": "code",
   "execution_count": null,
   "id": "3775908f-ca36-4846-8f38-5adca39217f2",
   "metadata": {
    "language": "sql",
    "name": "cell1"
   },
   "outputs": [],
   "source": [
    "-- Set context\n",
    "USE ROLE accountadmin;\n",
    "USE DATABASE staging_tasty_bytes;\n",
    "USE SCHEMA raw_pos;\n",
    "USE WAREHOUSE compute_wh;"
   ]
  },
  {
   "cell_type": "code",
   "execution_count": null,
   "id": "dfd78d46-46f3-40a7-be43-4ab79cf72a9f",
   "metadata": {
    "language": "sql",
    "name": "cell2"
   },
   "outputs": [],
   "source": [
    "SHOW TABLES IN staging_tasty_bytes.raw_pos;"
   ]
  }
 ],
 "metadata": {
  "kernelspec": {
   "display_name": "Streamlit Notebook",
   "name": "streamlit"
  },
  "lastEditStatus": {
   "authorEmail": "gilberto.hernandez@snowflake.com",
   "authorId": "6002244633419",
   "authorName": "GILBERTO",
   "lastEditTime": 1741667434593,
   "notebookId": "sd4b3qffhw3yzmzwpcr2",
   "sessionId": "2ad2d56d-f367-4eba-abad-28f4dc5b5f95"
  }
 },
 "nbformat": 4,
 "nbformat_minor": 5
}
*
æ´«Ÿ 219dcb8efbfacbcbb884d5e2165d2b2c
ÿ
.github/workflows/main.ymlçname: Deploy Templatized Data Environment

on:
  pull_request:
    types: [closed]
    branches:
      - staging
      - main
  push:
    branches:
      - staging
      - main

jobs:
  deploy_data_environment:
    # Only run when PR is merged or on direct push to environment branches
    if: github.event_name == 'push' || (github.event_name == 'pull_request' && github.event.pull_request.merged == true)
    runs-on: ubuntu-latest

    env:
      # Read connection secret
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_ACCOUNT: ${{ secrets.SNOWFLAKE_ACCOUNT }}
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_USER: ${{ secrets.SNOWFLAKE_USER }}
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_PASSWORD: ${{ secrets.SNOWFLAKE_PASSWORD }}

    steps:
      # Checkout step is necessary to access repository files
      - name: Checkout repository
        uses: actions/checkout@v4

      # Determine environment based on target branch
      - name: Set environment
        id: set_env
        run: |
          TARGET_BRANCH="${GITHUB_BASE_REF:-${GITHUB_REF#refs/heads/}}"
          
          if [[ $TARGET_BRANCH == "staging" ]]; then
            echo "DEPLOY_ENV=staging" >> $GITHUB_ENV
            echo "Environment set to staging"
          elif [[ $TARGET_BRANCH == "main" ]]; then
            echo "DEPLOY_ENV=prod" >> $GITHUB_ENV
            echo "Environment set to production"
          else
            echo "Unexpected branch: $TARGET_BRANCH"
            exit 1
          fi

      # Install Snowflake CLI GitHub Action and point to config file
      - name: Install SnowflakeCLI
        uses: snowflakedb/snowflake-cli-action@v1.5
        with:
          cli-version: "latest"
          default-config-file-path: "config.toml"

      # Fetch latest changes from the repository to Snowflake
      - name: Fetch latest changes to Snowflake
        run: snow git fetch course_repo.public.advanced_data_engineering_snowflake

      # Deploy templates to the data environment -
      - name: Deploy templates to data environment
        run: |
          # Export TARGET_BRANCH for use in this step
          echo "Using branch: ${GITHUB_REF_NAME}"
          snow git execute @advanced_data_engineering_snowflake/branches/${GITHUB_REF_NAME}/module-1/hamburg_weather/pipeline/data/ \
          -D "env='${{ env.DEPLOY_ENV }}'" \
          --database=COURSE_REPO \
          --schema=PUBLIC
*
æ´«Ÿ 67499bc30af7f6d865c4e791be041004
ƒ
!module-1/hamburg_weather/main.ymlÚname: Deploy Templatized Data Environment

on:
  pull_request:
    types: [closed]
    branches:
      - staging
      - main
  push:
    branches:
      - staging
      - main

jobs:
  deploy_data_environment:
    # Only run when PR is merged or on direct push to environment branches
    if: github.event_name == 'push' || (github.event_name == 'pull_request' && github.event.pull_request.merged == true)
    runs-on: ubuntu-latest

    env:
      # Read connection secret
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_ACCOUNT: ${{ secrets.SNOWFLAKE_ACCOUNT }}
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_USER: ${{ secrets.SNOWFLAKE_USER }}
      SNOWFLAKE_CONNECTIONS_ADVANCED_DATA_ENGINEERING_SNOWFLAKE_PASSWORD: ${{ secrets.SNOWFLAKE_PASSWORD }}

    steps:
      # Checkout step is necessary to access repository files
      - name: Checkout repository
        uses: actions/checkout@v4

      # Determine environment based on target branch
      - name: Set environment
        id: set_env
        run: |
          TARGET_BRANCH="${GITHUB_BASE_REF:-${GITHUB_REF#refs/heads/}}"
          
          if [[ $TARGET_BRANCH == "staging" ]]; then
            echo "DEPLOY_ENV=staging" >> $GITHUB_ENV
            echo "Environment set to staging"
          elif [[ $TARGET_BRANCH == "main" ]]; then
            echo "DEPLOY_ENV=prod" >> $GITHUB_ENV
            echo "Environment set to production"
          else
            echo "Unexpected branch: $TARGET_BRANCH"
            exit 1
          fi

      # Install Snowflake CLI GitHub Action and point to config file
      - name: Install SnowflakeCLI
        uses: snowflakedb/snowflake-cli-action@v1.5
        with:
          cli-version: "latest"
          default-config-file-path: "config.toml"

      # Fetch latest changes from the repository to Snowflake
      - name: Fetch latest changes to Snowflake
        run: snow git fetch course_repo.public.advanced_data_engineering_snowflake

      # Deploy templates to the data environment -
      - name: Deploy templates to data environment
        run: |
          # Export TARGET_BRANCH for use in this step
          echo "Using branch: ${GITHUB_REF_NAME}"
          snow git execute @advanced_data_engineering_snowflake/branches/FIX-ME/module-1/hamburg_weather/pipeline/data/ \
          -D "env='${{  }}'" \
          --database=COURSE_REPO \
          --schema=PUBLIC*
æ´«Ÿ 96e69d9fbd237a22ed3cb757f94dfc65