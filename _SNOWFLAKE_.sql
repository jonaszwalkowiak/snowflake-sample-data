--------------------------------------------------------------------------------
-- 1. ROLA I UŻYTKOWNICY
--------------------------------------------------------------------------------
USE ROLE ACCOUNTADMIN;

-- Rola właściciela procesów dbt
CREATE OR REPLACE ROLE DBT_ROLE;

-- Podpięcie roli pod głównego użytkownika
GRANT ROLE DBT_ROLE TO USER NZIE;

-- Użytkownik techniczny dla dbt (auth: RSA key, brak hasła).
-- Klucz publiczny poniżej; klucz prywatny żyje lokalnie
-- w ~/.snowflake/dbt_user.p8
CREATE OR REPLACE USER DBT_USER
    DEFAULT_ROLE = DBT_ROLE
    MUST_CHANGE_PASSWORD = FALSE;

ALTER USER DBT_USER SET RSA_PUBLIC_KEY = 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAx/DDQlF9xOO1Kml9S99zrfw9uKn92yEdstjJjSlGG99JQMEEF8GG1IAHWXEdERxUt2pSJ6kJJuV+sMkc0ctIJiH2MXNhN4fpG1eESbgF/QM5XxVxfFm/wfKXLzldAH0Rt+Xe5ki4TTyU/copao2eeV5jmYblKIP668C0qQr+MmDyQ6KPw5Jvc1FgcJ+tzy8Jf70Zeh3Ds0FpFZu6QHx01yoJ+8zjgHQYLsQkGmb8M3zr/wK1YVmNrn4S2PV1bdVIvEdykeRO1Mek+dQzKN4luKWc6mZpN6iAMaPNOj/vznwTTBf4xDcImU0vkccQeJJp3zeDbnrFmQH0B3TAc17PFwIDAQAB';

GRANT ROLE DBT_ROLE TO USER DBT_USER;


--------------------------------------------------------------------------------
-- 2. WAREHOUSE (moc obliczeniowa)
--------------------------------------------------------------------------------
CREATE OR REPLACE WAREHOUSE DBT_WH
WITH WAREHOUSE_SIZE = 'XSMALL'
AUTO_SUSPEND = 60
AUTO_RESUME = TRUE
INITIALLY_SUSPENDED = TRUE;

GRANT USAGE ON WAREHOUSE DBT_WH TO ROLE DBT_ROLE;


--------------------------------------------------------------------------------
-- 3. BAZA DBT_ANALYTICS – warstwa analityczna (dbt tworzy obiekty)
--------------------------------------------------------------------------------
CREATE OR REPLACE DATABASE DBT_ANALYTICS;

GRANT ALL PRIVILEGES ON DATABASE DBT_ANALYTICS TO ROLE DBT_ROLE;
GRANT ALL PRIVILEGES ON SCHEMA DBT_ANALYTICS.PUBLIC TO ROLE DBT_ROLE;

-- Uprawnienia do obiektów tworzonych w przyszłości przez dbt
GRANT ALL PRIVILEGES
ON FUTURE TABLES
IN SCHEMA DBT_ANALYTICS.PUBLIC
TO ROLE DBT_ROLE;

GRANT ALL PRIVILEGES
ON FUTURE VIEWS
IN SCHEMA DBT_ANALYTICS.PUBLIC
TO ROLE DBT_ROLE;


--------------------------------------------------------------------------------
-- 4. DANE TESTOWE - prawa
--------------------------------------------------------------------------------
GRANT IMPORTED PRIVILEGES ON DATABASE SNOWFLAKE_SAMPLE_DATA TO ROLE DBT_ROLE;
