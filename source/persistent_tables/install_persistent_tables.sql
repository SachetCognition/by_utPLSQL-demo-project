-- Installation script for persistent tables with varying complexity
-- This script installs all tables in the correct order to handle dependencies

PROMPT Installing Simple Tables (Categories and Status Lookup)...
@source/persistent_tables/V2.01__simple_tables.sql

PROMPT Installing Medium Complexity Tables (Customers, Products, Orders)...
@source/persistent_tables/V2.02__medium_tables.sql

PROMPT Installing Complex Tables (Order Items, Audit Log, Inventory Transactions, Triggers)...
@source/persistent_tables/V2.03__complex_tables.sql

PROMPT All persistent tables installed successfully!
exit
