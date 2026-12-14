-- Leetcode 620. Not Boring Movies
-- Link: https://leetcode.com/problems/not-boring-movies/
-- Time Complexity : 
-- Space Complexity : 
-- Approach : 
-- Difficulty : Easy

# Write your MySQL query statement below
select *
from Cinema
where id % 2 != 0 and description != 'boring'
order by rating desc