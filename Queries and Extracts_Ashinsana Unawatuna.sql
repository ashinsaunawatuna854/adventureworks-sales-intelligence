-- Q 01 Monthly Sales Revenue, Order Count and Quantity by Month and Year.
SELECT
    YEAR(h.OrderDate) AS Sales_Year,
    MONTH(h.OrderDate) AS Sales_Month,
    ROUND(
    SUM(d.OrderQty * d.UnitPrice * (1 - d.UnitPriceDiscount)),
    2
	) AS Sales_Revenue,
    COUNT(DISTINCT h.SalesOrderID) AS Order_Count,
    SUM(d.OrderQty) AS Order_Quantity

FROM SalesOrderHeader h

INNER JOIN SalesOrderDetail d
    ON h.SalesOrderID = d.SalesOrderID

GROUP BY
    YEAR(h.OrderDate),
    MONTH(h.OrderDate)

ORDER BY
    Sales_Year,
    Sales_Month;
    
-- Q 02 Sales Revenue by Product Category and Product Subcategory

SELECT
    pc.ProductCategoryID,
    IFNULL(pc.Name, 'No Category') AS Product_Category,

    psc.ProductSubcategoryID,
    IFNULL(psc.Name, 'No Subcategory') AS Product_Subcategory,

    ROUND(
        SUM(d.OrderQty * d.UnitPrice * (1 - d.UnitPriceDiscount)),
        2
    ) AS Sales_Revenue

FROM salesorderdetail d

INNER JOIN product p
    ON d.ProductID = p.ProductID

LEFT JOIN productsubcategory psc
    ON p.ProductSubcategoryID = psc.ProductSubcategoryID

LEFT JOIN productcategory pc
    ON psc.ProductCategoryID = pc.ProductCategoryID

GROUP BY
    pc.ProductCategoryID,
    pc.Name,
    psc.ProductSubcategoryID,
    psc.Name

ORDER BY 
ProductCategoryID ASC,
Sales_Revenue DESC;

-- Q 03 Top 05 by Sales Revenue in Each Category - Using CTEs and Ranking Window Functions

WITH Product_Revenue_Table AS (      
    SELECT
    pc.ProductCategoryID,
    IFNULL(pc.Name, 'No Category') AS Product_Category,

    p.ProductID,
    p.Name AS Product_Name,

    ROUND(
        SUM(d.OrderQty * d.UnitPrice * (1 - d.UnitPriceDiscount)),
        2
    ) AS Sales_Revenue

FROM salesorderdetail d

INNER JOIN product p
    ON d.ProductID = p.ProductID

LEFT JOIN productsubcategory psc
    ON p.ProductSubcategoryID = psc.ProductSubcategoryID

LEFT JOIN productcategory pc
    ON psc.ProductCategoryID = pc.ProductCategoryID 
    
    GROUP BY
    pc.ProductCategoryID,
    pc.Name,
    p.ProductID,
    p.Name 
    ),
    
    Product_Ranking_Table AS
(
    SELECT
        *,
        RANK() OVER (
            PARTITION BY ProductCategoryID
            ORDER BY Sales_Revenue DESC
        ) AS Product_Rank

    FROM Product_Revenue_Table
)

SELECT
    Product_Category,
    Product_Name,
    Sales_Revenue,
    Product_Rank

FROM Product_Ranking_Table

WHERE Product_Rank <= 5

ORDER BY
    Product_Category,
    Product_Rank;  
    
    -- Q 04 Sales teritorries ranked by annual revenue and precentage from annual total
    
WITH Territory_Revenue_Table AS (
    SELECT
    st.TerritoryID, st.Name AS Territory_Name,
    YEAR (h.OrderDate) AS Sales_Year,
    ROUND(
    SUM(d.OrderQty * d.UnitPrice * (1- d.UnitPriceDiscount)), 2 )
        AS Sales_Revenue 
	
FROM SalesTerritory st

INNER JOIN SalesOrderHeader h
          ON st.TerritoryID = h.TerritoryID
          
INNER JOIN SalesOrderDetail d
         ON h.SalesOrderID = d.SalesOrderID
         
GROUP BY
       st.TerritoryID,
       st.Name,
       YEAR (h.OrderDate)
),
Territory_Rank_Avg_Table AS(
SELECT *,
RANK () OVER (
PARTITION BY Sales_Year
ORDER BY Sales_Revenue DESC) AS Revenue_Rank,

SUM(Sales_Revenue) OVER (
PARTITION BY Sales_Year ) AS Total_Annual_Revenue

FROM Territory_Revenue_Table
)
SELECT 
Sales_Year,
Territory_Name,
Sales_Revenue,
Revenue_Rank,
ROUND(Sales_Revenue / Total_Annual_Revenue * 100, 2) AS Revenue_Percentage

FROM Territory_Rank_Avg_Table

ORDER BY
Sales_Year,
Revenue_Rank;

-- Q 05 Monthly revenue, previous-month revenue and month-on-month percentage change using LAG

WITH Monthly_Revenue AS(
SELECT
    DATE_FORMAT(h.OrderDate, '%Y-%m')
            AS Sales_Month,
  ROUND(
    SUM(d.OrderQty * d.UnitPrice * (1- d.UnitPriceDiscount)), 2 )
        AS Sales_Revenue 

FROM salesorderheader h

INNER JOIN salesorderdetail d
          ON h.SalesOrderID = d.SalesOrderID
          
GROUP BY 
     DATE_FORMAT(h.OrderDate, '%Y-%m')
     ),
     
Revenue_Comparison AS (
SELECT
Sales_Month,
Sales_Revenue,
LAG(Sales_Revenue) OVER (ORDER BY Sales_Month) AS Previous_Month_Revenue

FROM Monthly_Revenue
)
SELECT
Sales_Month,
Sales_Revenue,
Previous_Month_Revenue,
ROUND(
(Sales_Revenue - Previous_Month_Revenue)/Previous_Month_Revenue * 100, 2)
AS MoM_Change

FROM Revenue_Comparison

ORDER BY 
Sales_Month;

-- For 2022-05 Previous Month Revenue is shown as NULL since there is No previous month

-- Q 06 Products whose annual sales declined versus the Previous year

WITH Annual_Product_Revenue AS (
 SELECT
 YEAR (h.OrderDate) AS Sales_Year,
 p.ProductID,
 P.Name AS Product_Name,
 ROUND(
    SUM(d.OrderQty * d.UnitPrice * (1- d.UnitPriceDiscount)), 2 )
        AS Sales_Revenue
        
FROM salesorderheader h

INNER JOIN salesorderdetail d
ON h.SalesOrderID = d.SalesOrderID

INNER JOIN product p
ON d.ProductID = p.ProductID
     
GROUP BY
YEAR (h.OrderDate),
p.ProductID,
p.Name
),

Product_Sales_Comparison AS (
SELECT
Sales_Year,
ProductID,
Product_Name,
Sales_Revenue,
LAG(Sales_Revenue) OVER (
    PARTITION BY ProductID
    ORDER BY Sales_Year)
    AS Previous_Year_Revenue
    
FROM Annual_Product_Revenue
)
SELECT
Sales_Year,
ProductID,
Product_Name,
Previous_Year_Revenue,
Sales_Revenue,
  ROUND(
        Previous_Year_Revenue - Sales_Revenue,
        2
    ) AS Revenue_Decline

FROM Product_Sales_Comparison

WHERE Previous_Year_Revenue > Sales_Revenue

ORDER BY Sales_Year,
         Revenue_Decline DESC;

-- 07. Customers with No orders with in the last 12 Months.

WITH Latest_Date AS (
     SELECT MAX(h.orderdate) AS Max_Date
     FROM salesorderheader h
     ),
Reference_Period AS (
SELECT 
        DATE_SUB(
            DATE_SUB(Max_Date, INTERVAL DAYOFMONTH(Max_Date) - 1 DAY), -- DAYOFMONTH(Max_Date) - 1 DAY Takes back to the first day of the latest month (01.06.2025)
            INTERVAL 12 MONTH -- DATE_SUB and INTERVAL 12 MONTH Takes back to the 1st date of the 12 months earlier. (01.06.2024)
        ) AS start_date,

LAST_DAY(
            DATE_SUB(Max_Date, INTERVAL 1 MONTH) -- Takes back to the last day of the previous complete month (31.05.2025)
        ) AS End_date
    FROM Latest_Date
    )
SELECT c.CustomerID
       
FROM Customer c 

JOIN Reference_Period rp

WHERE NOT EXISTS (
SELECT * 
FROM salesorderheader h
WHERE h.CustomerID = c.CustomerID
AND rp.Start_Date <= h.OrderDate
AND rp.End_Date >= h.OrderDate
)
ORDER BY c.CustomerID ASC;

-- Reference period is from 01.06.2024 to 31.05.2025 

-- Q8 Reusable SQL Extraction views for PowerBI

-- Fact Sales Table

CREATE OR REPLACE VIEW vw_FactSales AS

SELECT
    d.SalesOrderDetailID,
    h.SalesOrderID,
	
    h.CustomerID,
    d.ProductID,
    h.TerritoryID,

    h.OrderDate,
    h.DueDate,
    
    d.OrderQty,
    d.UnitPrice,
    d.UnitPriceDiscount,
    p.standardcost
    
    FROM salesorderheader h 
	
    INNER JOIN salesorderdetail d
    ON h.SalesOrderID = d.SalesOrderID
    
    INNER JOIN product p 
    ON d.ProductID = p.ProductID;
 
 -- 02. Dim Product Table
 
 CREATE OR REPLACE VIEW vw_DimProduct AS

SELECT
    p.ProductID,
    p.Name AS ProductName,
    p.StandardCost,

    psc.ProductSubcategoryID,
    psc.Name AS SubcategoryName,

    pc.ProductCategoryID,
    pc.Name AS CategoryName

FROM Product p

LEFT JOIN ProductSubcategory psc
    ON p.ProductSubcategoryID =
       psc.ProductSubcategoryID

LEFT JOIN ProductCategory pc
    ON psc.ProductCategoryID =
       pc.ProductCategoryID;
 
-- Two SQL views are created. Other SQL files are used as it is in PowerBI.




