USE ROLE ACCOUNTADMIN;
USE WAREHOUSE portfolio_wh;
USE SCHEMA procurement.raw;

CALL load_raw_table('Purchasing', 'Vendor');
CALL load_raw_table('Purchasing', 'ProductVendor');
CALL load_raw_table('Purchasing', 'PurchaseOrderHeader');
CALL load_raw_table('Purchasing', 'PurchaseOrderDetail');
CALL load_raw_table('Production', 'Product');
CALL load_raw_table('Production', 'ProductCategory');
CALL load_raw_table('Production', 'ProductSubcategory');
CALL load_raw_table('Production', 'ProductCostHistory');
CALL load_raw_table('Sales', 'Currency');
CALL load_raw_table('Sales', 'CurrencyRate');