-- ============================================================================
-- SPOTIFY DATABASE - SAMPLE QUERIES
-- Advanced SQL examples using CTEs and Window Functions
-- ============================================================================

-- ============================================================================
-- QUERY 1: Top Genre by Country
-- Find each country's most listened genre based on total minutes
-- Uses: CTE, Window Function (ROW_NUMBER), Aggregation
-- ============================================================================

WITH CountryGenreStats AS (
    SELECT 
        U.Country,
        S.Genre,
        SUM(DSS.MinutesListened) AS TotalMinutes,
        ROW_NUMBER() OVER (
            PARTITION BY U.Country 
            ORDER BY SUM(DSS.MinutesListened) DESC
        ) AS rn
    FROM Users U
    JOIN Daily_Song_Stats DSS ON U.UserID = DSS.UserID
    JOIN Songs S ON DSS.ArtistID = S.ArtistID AND DSS.SongTitle = S.SongTitle
    GROUP BY U.Country, S.Genre
)
SELECT 
    Country, 
    Genre AS TopGenre, 
    TotalMinutes
FROM CountryGenreStats
WHERE rn = 1
ORDER BY TotalMinutes DESC;


-- ============================================================================
-- QUERY 2: Top Genre for Young Women in Western Countries
-- Demographic-specific analysis: Female users under 30 in select countries
-- Uses: Subquery, Window Function, Date Functions, Filtering
-- ============================================================================

SELECT Ulke AS Country, Genre, Dakika AS Minutes
FROM (
    SELECT 
        u.Country AS Ulke,
        s.Genre,
        SUM(dss.MinutesListened) AS Dakika,
        ROW_NUMBER() OVER (
            PARTITION BY u.Country 
            ORDER BY SUM(dss.MinutesListened) DESC
        ) AS rn
    FROM Daily_Song_Stats dss
    JOIN Users u ON dss.UserID = u.UserID
    JOIN Songs s ON dss.ArtistID = s.ArtistID AND dss.SongTitle = s.SongTitle
    WHERE u.Gender = 'F'
        AND TIMESTAMPDIFF(YEAR, u.DateOfBirth, CURDATE()) < 30
        AND u.Country IN ('UK', 'Germany', 'France', 'Turkey', 'Spain')
        AND s.Genre IS NOT NULL
    GROUP BY u.Country, s.Genre
) ranked
WHERE rn = 1
ORDER BY Dakika DESC;


-- ============================================================================
-- ADDITIONAL SAMPLE QUERIES
-- ============================================================================

-- Top 10 most streamed songs
SELECT 
    a.ArtistName,
    s.SongTitle,
    s.Genre,
    s.TotalStreams
FROM Songs s
JOIN Artists a ON s.ArtistID = a.ArtistID
ORDER BY s.TotalStreams DESC
LIMIT 10;


-- Users with most playlists
SELECT 
    u.Username,
    COUNT(*) AS PlaylistCount
FROM Users u
JOIN Playlists p ON u.UserID = p.OwnerID
GROUP BY u.UserID, u.Username
ORDER BY PlaylistCount DESC
LIMIT 10;


-- Artist follower count
SELECT 
    a.ArtistName,
    a.MonthlyListeners,
    COUNT(ufa.UserID) AS Followers
FROM Artists a
LEFT JOIN User_Follows_Artist ufa ON a.ArtistID = ufa.ArtistID
GROUP BY a.ArtistID, a.ArtistName, a.MonthlyListeners
ORDER BY Followers DESC
LIMIT 10;


-- Premium vs Free user distribution by country
SELECT 
    Country,
    CurrentPlan,
    COUNT(*) AS UserCount
FROM Users
GROUP BY Country, CurrentPlan
ORDER BY Country, UserCount DESC;
