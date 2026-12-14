-- Leetcode 1683. Invalid Tweets
-- Link: https://leetcode.com/problems/invalid-tweets/
-- Time Complexity : 
-- Space Complexity : 
-- Approach : 
-- Difficulty : Easy

# Write your MySQL query statement below
select tweet_id 
from Tweets
where CHAR_LENGTH(content) > 15