-- ============================================================================
-- SPOTIFY DATABASE TRIGGERS
-- Business logic enforcement and data security
-- ============================================================================

DELIMITER $$

-- ============================================================================
-- USER TRIGGERS
-- ============================================================================

-- Validate age (minimum 13) and hash password on insert
CREATE TRIGGER trg_users_before_insert
BEFORE INSERT ON Users
FOR EACH ROW
BEGIN
    -- Age validation (COPPA compliance)
    IF NEW.DateOfBirth IS NOT NULL AND TIMESTAMPDIFF(YEAR, NEW.DateOfBirth, CURDATE()) < 13 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must be at least 13 years old.';
    END IF;
    
    -- Password validation
    IF NEW.PasswordHash IS NULL OR CHAR_LENGTH(NEW.PasswordHash) < 6 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password must be at least 6 characters.';
    END IF;
    
    -- Auto-hash password if not already hashed (64 chars = SHA256)
    IF CHAR_LENGTH(NEW.PasswordHash) != 64 THEN
        SET NEW.PasswordHash = SHA2(NEW.PasswordHash, 256);
    END IF;
END$$

-- Validate age and hash password on update
CREATE TRIGGER trg_users_before_update
BEFORE UPDATE ON Users
FOR EACH ROW
BEGIN
    -- Age validation on DOB change
    IF NEW.DateOfBirth IS NOT NULL AND NEW.DateOfBirth != OLD.DateOfBirth THEN
        IF TIMESTAMPDIFF(YEAR, NEW.DateOfBirth, CURDATE()) < 13 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User must be at least 13 years old.';
        END IF;
    END IF;
    
    -- Password hashing on change
    IF NEW.PasswordHash IS NOT NULL AND (OLD.PasswordHash IS NULL OR NEW.PasswordHash != OLD.PasswordHash) THEN
        IF CHAR_LENGTH(NEW.PasswordHash) < 6 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New password must be at least 6 characters.';
        END IF;
        IF CHAR_LENGTH(NEW.PasswordHash) != 64 THEN
            SET NEW.PasswordHash = SHA2(NEW.PasswordHash, 256);
        END IF;
    END IF;
END$$

-- ============================================================================
-- CREDIT CARD TRIGGERS (Security)
-- ============================================================================

-- Hash card number and store only last 4 digits on insert
CREATE TRIGGER trg_creditcard_before_insert
BEFORE INSERT ON Credit_Card
FOR EACH ROW
BEGIN
    IF NEW.CardNumber IS NOT NULL AND CHAR_LENGTH(NEW.CardNumber) = 16 THEN
        -- Store only last 4 digits
        SET NEW.CardLastFour = RIGHT(NEW.CardNumber, 4);
        -- Hash full card number
        SET NEW.CardHash = SHA2(NEW.CardNumber, 256);
        -- Clear original card number (security)
        SET NEW.CardNumber = NULL;
    ELSEIF (NEW.CardLastFour IS NULL OR CHAR_LENGTH(NEW.CardLastFour) != 4) 
           OR (NEW.CardHash IS NULL OR CHAR_LENGTH(NEW.CardHash) = 0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Must provide 16-digit CardNumber or pre-hashed fields.';
    END IF;
END$$

-- Hash card number on update
CREATE TRIGGER trg_creditcard_before_update
BEFORE UPDATE ON Credit_Card
FOR EACH ROW
BEGIN
    IF NEW.CardNumber IS NOT NULL AND CHAR_LENGTH(NEW.CardNumber) = 16 THEN
        SET NEW.CardLastFour = RIGHT(NEW.CardNumber, 4);
        SET NEW.CardHash = SHA2(NEW.CardNumber, 256);
        SET NEW.CardNumber = NULL;
    ELSEIF (NEW.CardLastFour IS NULL OR CHAR_LENGTH(NEW.CardLastFour) != 4) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CardLastFour must be 4 digits.';
    END IF;
END$$

-- ============================================================================
-- SONG STATS TRIGGER
-- ============================================================================

-- Auto-increment TotalStreams when play stats are recorded
CREATE TRIGGER trg_dailysongstats_after_insert
AFTER INSERT ON Daily_Song_Stats
FOR EACH ROW
BEGIN
    IF NEW.PlayCount IS NOT NULL AND NEW.PlayCount > 0 THEN
        UPDATE Songs
        SET TotalStreams = TotalStreams + NEW.PlayCount
        WHERE ArtistID = NEW.ArtistID AND SongTitle = NEW.SongTitle;
    END IF;
END$$

-- ============================================================================
-- SONG VALIDATION TRIGGERS
-- ============================================================================

-- Ensure songs in albums have track numbers - insert
CREATE TRIGGER trg_songs_album_rule_insert
BEFORE INSERT ON Songs
FOR EACH ROW
BEGIN
    IF NEW.AlbumTitle IS NOT NULL AND NEW.TrackNumber IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Songs in an album must have a TrackNumber.';
    END IF;
END$$

-- Ensure songs in albums have track numbers - update
CREATE TRIGGER trg_songs_album_rule_update
BEFORE UPDATE ON Songs
FOR EACH ROW
BEGIN
    IF NEW.AlbumTitle IS NOT NULL AND NEW.TrackNumber IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Songs in an album must have a TrackNumber.';
    END IF;
END$$

-- ============================================================================
-- PLAYLIST COLLABORATOR TRIGGERS
-- ============================================================================

-- Prevent owner from being added as collaborator - insert
CREATE TRIGGER trg_playlist_collab_self_insert
BEFORE INSERT ON Playlist_Collaborators
FOR EACH ROW
BEGIN
    IF NEW.OwnerID = NEW.CollaboratorID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Playlist owner cannot be added as collaborator.';
    END IF;
END$$

-- Prevent owner from being added as collaborator - update
CREATE TRIGGER trg_playlist_collab_self_update
BEFORE UPDATE ON Playlist_Collaborators
FOR EACH ROW
BEGIN
    IF NEW.OwnerID = NEW.CollaboratorID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Playlist owner cannot be added as collaborator.';
    END IF;
END$$

DELIMITER ;
