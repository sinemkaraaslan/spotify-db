-- ============================================================================
-- SPOTIFY DATABASE SCHEMA
-- A relational database design modeling Spotify's core functionality
-- ============================================================================

DROP DATABASE IF EXISTS SpotifyDB;
CREATE DATABASE SpotifyDB CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE SpotifyDB;

-- ============================================================================
-- 1. SUBSCRIPTION PLANS
-- ============================================================================
CREATE TABLE Subscription_Plans (
    PlanName VARCHAR(50),
    MonthlyPrice DECIMAL(5,2) NOT NULL,
    IsAdFree BOOLEAN NOT NULL,
    MaxProfiles INT NOT NULL,
    
    CONSTRAINT pk_subscription_plans PRIMARY KEY (PlanName),
    CONSTRAINT chk_monthly_price_positive CHECK (MonthlyPrice >= 0),
    CONSTRAINT chk_max_profiles_positive CHECK (MaxProfiles > 0)
);

INSERT INTO Subscription_Plans (PlanName, MonthlyPrice, IsAdFree, MaxProfiles) VALUES
('Free', 0, 0, 1),
('Premium Individual', 29.99, 1, 1),
('Premium Student', 14.99, 1, 1),
('Premium Family', 49.99, 1, 6);

-- ============================================================================
-- 2. USERS
-- ============================================================================
CREATE TABLE Users (
    UserID BIGINT AUTO_INCREMENT,
    Username VARCHAR(50) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    PasswordHash VARCHAR(255) NOT NULL,
    Country VARCHAR(50),
    DateOfBirth DATE,
    Gender ENUM('F','M'),
    JoinDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    CurrentPlan VARCHAR(50) DEFAULT 'Free',
    
    CONSTRAINT pk_users PRIMARY KEY (UserID),
    CONSTRAINT uq_users_username UNIQUE (Username),
    CONSTRAINT uq_users_email UNIQUE (Email),
    CONSTRAINT fk_users_plan FOREIGN KEY (CurrentPlan) 
        REFERENCES Subscription_Plans(PlanName) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_users_email_format CHECK (Email LIKE '%@%.%'),
    CONSTRAINT chk_users_dob_reasonable CHECK (DateOfBirth IS NULL OR DateOfBirth > '1900-01-01')
);

-- User follows user (self-referencing many-to-many)
CREATE TABLE User_Follows_User (
    FollowerID BIGINT NOT NULL,
    FollowingID BIGINT NOT NULL,
    FollowDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_user_follows_user PRIMARY KEY (FollowerID, FollowingID),
    CONSTRAINT fk_ufu_follower FOREIGN KEY (FollowerID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_ufu_following FOREIGN KEY (FollowingID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT chk_ufu_no_self_follow CHECK (FollowerID != FollowingID)
);

-- ============================================================================
-- 3. PAYMENT METHODS (ISA Hierarchy)
-- ============================================================================
CREATE TABLE Payment_Methods (
    UserID BIGINT NOT NULL,
    MethodType ENUM('CreditCard','PayPal') NOT NULL,
    AddedDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    IsActive BOOLEAN DEFAULT TRUE,
    
    CONSTRAINT pk_payment_methods PRIMARY KEY (UserID, MethodType),
    CONSTRAINT fk_pm_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE
);

-- Credit Card (ISA child)
CREATE TABLE Credit_Card (
    UserID BIGINT NOT NULL,
    MethodType ENUM('CreditCard','PayPal') NOT NULL DEFAULT 'CreditCard',
    CardNumber CHAR(16) NULL,
    CardLastFour CHAR(4),
    CardHash VARCHAR(255),
    ExpiryDate DATE NOT NULL,
    CardHolderName VARCHAR(100) NOT NULL,
    
    CONSTRAINT pk_credit_card PRIMARY KEY (UserID, MethodType),
    CONSTRAINT fk_cc_payment FOREIGN KEY (UserID, MethodType) 
        REFERENCES Payment_Methods(UserID, MethodType) ON DELETE CASCADE,
    CONSTRAINT chk_cc_method_type CHECK (MethodType = 'CreditCard')
);

-- PayPal Account (ISA child)
CREATE TABLE Paypal_Account (
    UserID BIGINT NOT NULL,
    MethodType ENUM('CreditCard','PayPal') NOT NULL DEFAULT 'PayPal',
    PaypalEmail VARCHAR(255) NOT NULL,
    
    CONSTRAINT pk_paypal_account PRIMARY KEY (UserID, MethodType),
    CONSTRAINT fk_pp_payment FOREIGN KEY (UserID, MethodType) 
        REFERENCES Payment_Methods(UserID, MethodType) ON DELETE CASCADE,
    CONSTRAINT chk_pp_method_type CHECK (MethodType = 'PayPal'),
    CONSTRAINT chk_pp_email_format CHECK (PaypalEmail LIKE '%@%.%')
);

-- ============================================================================
-- 4. MUSIC - ARTISTS
-- ============================================================================
CREATE TABLE Artists (
    ArtistID BIGINT AUTO_INCREMENT,
    ArtistName VARCHAR(255) NOT NULL,
    Country VARCHAR(50),
    IsVerified BOOLEAN DEFAULT FALSE,
    MonthlyListeners INT UNSIGNED DEFAULT 0,
    ArtistType ENUM('Solo_Female', 'Solo_Male', 'Band', 'Other') NOT NULL DEFAULT 'Other',
    
    CONSTRAINT pk_artists PRIMARY KEY (ArtistID),
    CONSTRAINT uq_artists_name UNIQUE (ArtistName)
);

-- User follows artist (many-to-many)
CREATE TABLE User_Follows_Artist (
    UserID BIGINT NOT NULL,
    ArtistID BIGINT NOT NULL,
    FollowDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_user_follows_artist PRIMARY KEY (UserID, ArtistID),
    CONSTRAINT fk_ufa_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_ufa_artist FOREIGN KEY (ArtistID) 
        REFERENCES Artists(ArtistID) ON DELETE CASCADE
);

-- ============================================================================
-- 5. ALBUMS (Weak Entity - depends on Artists)
-- ============================================================================
CREATE TABLE Albums (
    ArtistID BIGINT NOT NULL,
    AlbumTitle VARCHAR(255) NOT NULL,
    ReleaseDate DATE,
    AlbumType ENUM('Album','Single','EP','Compilation') DEFAULT 'Album',
    
    CONSTRAINT pk_albums PRIMARY KEY (ArtistID, AlbumTitle),
    CONSTRAINT fk_albums_artist FOREIGN KEY (ArtistID) 
        REFERENCES Artists(ArtistID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- ============================================================================
-- 6. SONGS (Weak Entity - depends on Albums)
-- ============================================================================
CREATE TABLE Songs (
    ArtistID BIGINT NOT NULL,
    SongTitle VARCHAR(255) NOT NULL,
    AlbumTitle VARCHAR(255) NOT NULL,
    TrackNumber SMALLINT UNSIGNED,
    DurationSeconds INT UNSIGNED NOT NULL,
    Genre VARCHAR(50),
    IsExplicit BOOLEAN DEFAULT FALSE,
    TotalStreams BIGINT UNSIGNED DEFAULT 0,
    
    CONSTRAINT pk_songs PRIMARY KEY (ArtistID, SongTitle),
    CONSTRAINT fk_songs_album FOREIGN KEY (ArtistID, AlbumTitle) 
        REFERENCES Albums(ArtistID, AlbumTitle) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_songs_duration_positive CHECK (DurationSeconds > 0),
    CONSTRAINT chk_songs_duration_reasonable CHECK (DurationSeconds < 7200),
    CONSTRAINT chk_songs_track_number CHECK (TrackNumber IS NULL OR TrackNumber > 0)
);

-- Liked songs (many-to-many: Users - Songs)
CREATE TABLE Liked_Songs (
    UserID BIGINT NOT NULL,
    ArtistID BIGINT NOT NULL,
    SongTitle VARCHAR(255) NOT NULL,
    LikedDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_liked_songs PRIMARY KEY (UserID, ArtistID, SongTitle),
    CONSTRAINT fk_ls_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_ls_song FOREIGN KEY (ArtistID, SongTitle) 
        REFERENCES Songs(ArtistID, SongTitle) ON DELETE CASCADE
);

-- ============================================================================
-- 7. PLAYLISTS (Weak Entity - depends on Users)
-- ============================================================================
CREATE TABLE Playlists (
    OwnerID BIGINT NOT NULL,
    PlaylistName VARCHAR(255) NOT NULL,
    IsPublic BOOLEAN DEFAULT TRUE,
    CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_playlists PRIMARY KEY (OwnerID, PlaylistName),
    CONSTRAINT fk_playlists_owner FOREIGN KEY (OwnerID) 
        REFERENCES Users(UserID) ON DELETE CASCADE
);

-- Playlist collaborators (many-to-many: Users - Playlists)
CREATE TABLE Playlist_Collaborators (
    OwnerID BIGINT NOT NULL,
    PlaylistName VARCHAR(255) NOT NULL,
    CollaboratorID BIGINT NOT NULL,
    Role ENUM('Viewer', 'Editor') DEFAULT 'Editor',
    AddedDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_playlist_collaborators PRIMARY KEY (OwnerID, PlaylistName, CollaboratorID),
    CONSTRAINT fk_pc_playlist FOREIGN KEY (OwnerID, PlaylistName) 
        REFERENCES Playlists(OwnerID, PlaylistName) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_pc_collaborator FOREIGN KEY (CollaboratorID) 
        REFERENCES Users(UserID) ON DELETE CASCADE
    -- Owner cannot be collaborator check is enforced via trigger
);

-- Playlist songs (many-to-many: Playlists - Songs)
CREATE TABLE Playlist_Songs (
    OwnerID BIGINT NOT NULL,
    PlaylistName VARCHAR(255) NOT NULL,
    ArtistID BIGINT NOT NULL,
    SongTitle VARCHAR(255) NOT NULL,
    Position INT UNSIGNED NOT NULL,
    
    CONSTRAINT pk_playlist_songs PRIMARY KEY (OwnerID, PlaylistName, ArtistID, SongTitle),
    CONSTRAINT fk_ps_playlist FOREIGN KEY (OwnerID, PlaylistName) 
        REFERENCES Playlists(OwnerID, PlaylistName) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ps_song FOREIGN KEY (ArtistID, SongTitle) 
        REFERENCES Songs(ArtistID, SongTitle) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_ps_position_positive CHECK (Position > 0)
);

-- ============================================================================
-- 8. PODCASTS
-- ============================================================================
CREATE TABLE Publishers (
    PublisherID BIGINT AUTO_INCREMENT,
    PublisherName VARCHAR(255) NOT NULL,
    Country VARCHAR(50),
    
    CONSTRAINT pk_publishers PRIMARY KEY (PublisherID),
    CONSTRAINT uq_publishers_name UNIQUE (PublisherName)
);

-- Podcast shows (weak entity - depends on Publishers)
CREATE TABLE Podcast_Shows (
    PublisherID BIGINT NOT NULL,
    ShowTitle VARCHAR(255) NOT NULL,
    Category VARCHAR(100),
    
    CONSTRAINT pk_podcast_shows PRIMARY KEY (PublisherID, ShowTitle),
    CONSTRAINT fk_ps_publisher FOREIGN KEY (PublisherID) 
        REFERENCES Publishers(PublisherID) 
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- User follows podcast (many-to-many: Users - Podcast_Shows)
CREATE TABLE User_Follows_Podcast (
    UserID BIGINT NOT NULL,
    PublisherID BIGINT NOT NULL,
    ShowTitle VARCHAR(255) NOT NULL,
    FollowDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT pk_user_follows_podcast PRIMARY KEY (UserID, PublisherID, ShowTitle),
    CONSTRAINT fk_ufp_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_ufp_show FOREIGN KEY (PublisherID, ShowTitle) 
        REFERENCES Podcast_Shows(PublisherID, ShowTitle) 
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- Episodes (weak entity - depends on Podcast_Shows)
CREATE TABLE Episodes (
    PublisherID BIGINT NOT NULL,
    ShowTitle VARCHAR(255) NOT NULL,
    EpisodeNumber INT UNSIGNED NOT NULL,
    EpisodeTitle VARCHAR(255) NOT NULL,
    DurationSeconds INT UNSIGNED NOT NULL,
    ReleaseDate DATE,
    
    CONSTRAINT pk_episodes PRIMARY KEY (PublisherID, ShowTitle, EpisodeNumber),
    CONSTRAINT fk_episodes_show FOREIGN KEY (PublisherID, ShowTitle) 
        REFERENCES Podcast_Shows(PublisherID, ShowTitle) 
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_episodes_duration_positive CHECK (DurationSeconds > 0),
    CONSTRAINT chk_episodes_duration_reasonable CHECK (DurationSeconds < 28800),
    CONSTRAINT chk_episodes_number_positive CHECK (EpisodeNumber > 0)
);

-- ============================================================================
-- 9. STATISTICS
-- ============================================================================

-- Daily song stats (ternary relationship)
CREATE TABLE Daily_Song_Stats (
    UserID BIGINT NOT NULL,
    ArtistID BIGINT NOT NULL,
    SongTitle VARCHAR(255) NOT NULL,
    StatDate DATE NOT NULL,
    PlayCount INT UNSIGNED DEFAULT 0,
    MinutesListened INT UNSIGNED DEFAULT 0,
    
    CONSTRAINT pk_daily_song_stats PRIMARY KEY (UserID, ArtistID, SongTitle, StatDate),
    CONSTRAINT fk_dss_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_dss_song FOREIGN KEY (ArtistID, SongTitle) 
        REFERENCES Songs(ArtistID, SongTitle) ON DELETE CASCADE,
    CONSTRAINT chk_dss_play_count CHECK (PlayCount >= 0),
    CONSTRAINT chk_dss_minutes CHECK (MinutesListened >= 0)
);

-- Daily podcast stats (ternary relationship)
CREATE TABLE Daily_Podcast_Stats (
    UserID BIGINT NOT NULL,
    PublisherID BIGINT NOT NULL,
    ShowTitle VARCHAR(255) NOT NULL,
    StatDate DATE NOT NULL,
    PlayCount INT UNSIGNED DEFAULT 0,
    MinutesListened INT UNSIGNED DEFAULT 0,
    
    CONSTRAINT pk_daily_podcast_stats PRIMARY KEY (UserID, PublisherID, ShowTitle, StatDate),
    CONSTRAINT fk_dps_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_dps_show FOREIGN KEY (PublisherID, ShowTitle) 
        REFERENCES Podcast_Shows(PublisherID, ShowTitle) ON DELETE CASCADE,
    CONSTRAINT chk_dps_play_count CHECK (PlayCount >= 0),
    CONSTRAINT chk_dps_minutes CHECK (MinutesListened >= 0),
    CONSTRAINT chk_dps_reasonable_daily CHECK (MinutesListened <= 1440)
);

-- ============================================================================
-- 10. WRAPPED (Annual Summary)
-- ============================================================================

-- Music wrapped (weak entity - depends on Users)
CREATE TABLE Wrapped_Annual (
    UserID BIGINT NOT NULL,
    Year INT NOT NULL,
    TotalMinutes INT UNSIGNED DEFAULT 0,
    TotalPlays INT UNSIGNED DEFAULT 0,
    TopArtistID BIGINT,
    TopGenre VARCHAR(50),
    TopSongArtistID BIGINT,
    TopSongTitle VARCHAR(255),
    
    CONSTRAINT pk_wrapped_annual PRIMARY KEY (UserID, Year),
    CONSTRAINT fk_wa_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_wa_top_artist FOREIGN KEY (TopArtistID) 
        REFERENCES Artists(ArtistID) ON DELETE SET NULL,
    CONSTRAINT fk_wa_top_song FOREIGN KEY (TopSongArtistID, TopSongTitle) 
        REFERENCES Songs(ArtistID, SongTitle) ON DELETE SET NULL,
    CONSTRAINT chk_wa_year_reasonable CHECK (Year >= 2006 AND Year <= 2100),
    CONSTRAINT chk_wa_minutes_positive CHECK (TotalMinutes >= 0),
    CONSTRAINT chk_wa_plays_positive CHECK (TotalPlays >= 0)
);

-- Podcast wrapped (weak entity - depends on Users)
CREATE TABLE Podcast_Wrapped_Annual (
    UserID BIGINT NOT NULL,
    Year INT NOT NULL,
    TotalMinutes INT UNSIGNED DEFAULT 0,
    TotalPlays INT UNSIGNED DEFAULT 0,
    TopPublisherID BIGINT,
    TopShowTitle VARCHAR(255),
    
    CONSTRAINT pk_podcast_wrapped_annual PRIMARY KEY (UserID, Year),
    CONSTRAINT fk_pwa_user FOREIGN KEY (UserID) 
        REFERENCES Users(UserID) ON DELETE CASCADE,
    CONSTRAINT fk_pwa_top_show FOREIGN KEY (TopPublisherID, TopShowTitle) 
        REFERENCES Podcast_Shows(PublisherID, ShowTitle) ON DELETE SET NULL,
    CONSTRAINT chk_pwa_year_reasonable CHECK (Year >= 2006 AND Year <= 2100),
    CONSTRAINT chk_pwa_minutes_positive CHECK (TotalMinutes >= 0),
    CONSTRAINT chk_pwa_plays_positive CHECK (TotalPlays >= 0)
);

-- ============================================================================
-- 11. INDEXES (Performance optimization)
-- ============================================================================

CREATE INDEX idx_users_country ON Users(Country);
CREATE INDEX idx_users_plan ON Users(CurrentPlan);
CREATE INDEX idx_users_join_date ON Users(JoinDate);

CREATE INDEX idx_songs_genre ON Songs(Genre);
CREATE INDEX idx_songs_streams ON Songs(TotalStreams);

CREATE INDEX idx_artists_country ON Artists(Country);
CREATE INDEX idx_artists_listeners ON Artists(MonthlyListeners);

CREATE INDEX idx_dss_date ON Daily_Song_Stats(StatDate);
CREATE INDEX idx_dps_date ON Daily_Podcast_Stats(StatDate);

CREATE INDEX idx_wa_year ON Wrapped_Annual(Year);
CREATE INDEX idx_pwa_year ON Podcast_Wrapped_Annual(Year);
