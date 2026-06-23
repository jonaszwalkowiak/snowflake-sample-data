# [dbt] Snowflake - "TPC-H Sample Data"

**Data Modeling | dbt + Snowflake | Medallion architecture**

`SNOWFLAKE_SAMPLE_DATA --> raw --> staging --> marts (star schema)`

Reużywalny szablon projektu `dbt` zbudowany na wbudowanym w Snowflake zbiorze `SNOWFLAKE_SAMPLE_DATA.TPCH_SF10`. Jego celem jest praktyczne pokazanie warstwowego modelowania danych (`Medallion`) oraz przygotowania środowiska Snowflake w sposób gotowy do ponownego użycia - przejście na nowe, 30-dniowe konto trial wymaga zmiany **tylko** linii `account:` w `~/.dbt/profiles.yml` (bez edycji modeli i regeneracji kluczy).


1. Podpięcie źródła `SNOWFLAKE_SAMPLE_DATA.TPCH_SF{1,10,100}` jako `source` (skala konfigurowalna zmienną `tpch_schema`)
2. Przetworzenie danych przez warstwy ***raw*** -> ***staging*** -> ***marts*** przy użyciu `dbt`
3. Materializacja modelu wymiarowego (`star schema`) jako tabele gotowe pod analitykę

---

# Architektura danych

```
SNOWFLAKE_SAMPLE_DATA.TPCH_SF{1,10,100}
    └── raw/         views  — pass-through wszystkich 8 tabel TPCH
        └── staging/ views  — zmiana nazw kolumn, rzutowanie typów, brak logiki
                └── marts/core/ tables  — model wymiarowy (star schema)
                        ├── dim_customer   (customer + nation + region)
                        ├── dim_supplier   (supplier + nation + region)
                        ├── dim_part
                        ├── fct_orders     (jeden wiersz na zamówienie)
                        └── fct_lineitem   (jeden wiersz na pozycję — najniższe ziarno)
```

**`raw`** - surowe pass-through (`views`) wszystkich 8 tabel TPCH. Izolacja warstwy źródłowej od reszty projektu - bez sensu duplikować stabilny, wbudowany dataset.

**`staging`** - `views` z czystym, znormalizowanym nazewnictwem kolumn oraz rzutowaniem typów. Brak logiki biznesowej.

**`marts/core`** - `tables` z modelem wymiarowym (`star schema`). Wymiary (`dim_`) wzbogacone o złączenia (np. `customer` + `nation` + `region`), fakty (`fct_`) z wyliczonymi metrykami biznesowymi.

---

# Modele

### ■ Wymiary (`dim_`)

<details>
<summary>Kliknij, aby zobaczyć szczegółowy opis wymiarów</summary>

#### Opis: Tabele wymiarów wzbogacone o kontekst geograficzny

* **[dim_customer.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/models/marts/core/dim_customer.sql)** - jeden wiersz na klienta. Złączenie `customer` + `nation` + `region`. Ziarno = klient.
* **[dim_supplier.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/models/marts/core/dim_supplier.sql)** - jeden wiersz na dostawcę. Złączenie `supplier` + `nation` + `region`. Ziarno = dostawca.
* **[dim_part.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/models/marts/core/dim_part.sql)** - jeden wiersz na produkt / SKU. Ziarno = część.

#### Zagadnienia:
* `Denormalizacja` - spłaszczenie hierarchii `region -> nation -> customer/supplier` do jednej tabeli wymiaru (optymalizacja zapytań analitycznych)
* `Klucze główne` - testy `not_null` + `unique` na kluczach (`customer_id`, `supplier_id`, `part_id`)
* `accepted_values` - walidacja dozwolonej domeny kolumny `market_segment`
</details>


### ■ Fakty (`fct_`)

<details>
<summary>Kliknij, aby zobaczyć szczegółowy opis faktów</summary>

#### Opis: Tabele faktów z wyliczonymi metrykami biznesowymi

* **[fct_orders.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/models/marts/core/fct_orders.sql)** - jeden wiersz na zamówienie. Ziarno = zamówienie.
* **[fct_lineitem.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/models/marts/core/fct_lineitem.sql)** - jeden wiersz na pozycję zamówienia. Najniższe ziarno w TPCH (klucz złożony: `order_id` + `line_number`).

**Metryki wyliczane w `fct_lineitem`:**
* `net_amount` = `extended_price * (1 - discount_rate)` - wartość netto po rabacie
* `gross_amount` = `extended_price * (1 - discount_rate) * (1 + tax_rate)` - wartość brutto z podatkiem
* `cost_amount` = `supply_cost * quantity` - koszt zaopatrzenia
* `margin` = `net_amount - cost_amount` - marża (może być ujemna, gdy rabat przewyższa narzut)

#### Zagadnienia:
* `Klucz złożony` - test `dbt_utils.unique_combination_of_columns` na parze (`order_id`, `line_number`)
* `relationships` - testy integralności referencyjnej (FK) między faktami a wymiarami (`dim_customer`, `dim_supplier`, `dim_part`, `fct_orders`)
* `Carry-over` - przeniesienie `customer_id` z `orders` na poziom pozycji (uproszczenie zapytań analitycznych)
</details>

---

# Setup

### [Snowflake] Bootstrap konta

Konfiguracja środowiska | RSA Auth

1. **Snowsight** - uruchomienie skryptu

    Jako `ACCOUNTADMIN` wykonaj end-to-end [_SNOWFLAKE_.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/_SNOWFLAKE_.sql). Skrypt tworzy `DBT_ROLE`, `DBT_USER` (uwierzytelnianie kluczem `RSA`), `DBT_WH`, `DBT_ANALYTICS` oraz nadaje uprawnienia odczytu do `SNOWFLAKE_SAMPLE_DATA`.

2. **Klucz RSA** - klucz prywatny

    Klucz prywatny w `~/.snowflake/dbt_user.p8` (`chmod 600`). Klucz publiczny jest osadzony w skrypcie `_SNOWFLAKE_.sql` i współdzielony między kontami trial - bez regeneracji.


### [dbt] Profil połączenia

Dodanie wpisu do `~/.dbt/profiles.yml`

```yaml
snowflake_data_sedum:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <ACCOUNT_ID>          # np. XXXXXXX-YY12345
      user: DBT_USER
      private_key_path: ~/.snowflake/dbt_user.p8
      role: DBT_ROLE
      warehouse: DBT_WH
      database: DBT_ANALYTICS
      schema: PUBLIC
```


### [Uruchomienie]

```bash
dbt deps                              # instalacja paczek (dbt_utils)
dbt build                            # seed + run + test + snapshot
```

---

# Onboarding nowego konta trial

Cały projekt jest zaprojektowany tak, aby przejście na świeże, 30-dniowe konto trial było maksymalnie bezbolesne - wymaga **wyłącznie** poniższych kroków:

1. Rejestracja nowego konta trial -> zanotowanie `account ID`.
2. Uruchomienie [_SNOWFLAKE_.sql](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/_SNOWFLAKE_.sql) jako `ACCOUNTADMIN` na nowym koncie.
3. Aktualizacja **tylko** pola `account:` w `~/.dbt/profiles.yml`.
4. `dbt build`.

Klucz prywatny oraz klucz publiczny (osadzony w `_SNOWFLAKE_.sql`) są współdzielone między kontami trial - brak konieczności regeneracji.

---

# Najczęstsze komendy

```bash
dbt deps                              # instalacja paczek (dbt_utils)
dbt build                            # seed + run + test + snapshot
dbt run --select raw                  # tylko warstwa raw
dbt run --select staging              # tylko warstwa staging
dbt run --select marts                # tylko warstwa marts
dbt test                             # wszystkie testy
dbt compile --select <model>          # render SQL bez wykonania
```

---

# Skala danych

Domyślny scale factor to `SF10` (ustawiony w [dbt_project.yml](https://github.com/jonaszwalkowiak/snowflake-sample-data/blob/master/dbt_project.yml)). Nadpisanie:

```bash
dbt build --vars '{tpch_schema: TPCH_SF1}'
```

Dostępne schematy w `SNOWFLAKE_SAMPLE_DATA`: `TPCH_SF1`, `TPCH_SF10`, `TPCH_SF100`, `TPCH_SF1000`.
