# adventureworks-sales-intelligence
Database Connection and Refresh

The Power BI report connects to the MySQL database adventureworks_assessment using the MySQL Database connector. 
Data is imported from the SQL views vw_FactSales, vw_DimProduct, DimCustomer, and DimTerritory. 
The date table is created directly in Power BI using DAX. 

To refresh the report, ensure the MySQL server is running and open the Power BI file. Select Home → Refresh to load the latest data. 
If prompted, update the database credentials under File → Options and settings → Data source settings. All required SQL views must remain available for the refresh to work.
