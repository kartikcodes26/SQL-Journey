-- Leetcode 1527. Patients With a Condition
-- Link: https://leetcode.com/problems/patients-with-a-condition/
-- Time Complexity : 
-- Space Complexity : 
-- Approach : 
-- Difficulty : Easy

# Write your MySQL query statement below
select *
from Patients
where conditions like 'DIAB1%' or conditions like '% DIAB1%'