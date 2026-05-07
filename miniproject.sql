CREATE DATABASE SocialNetwork;
USE SocialNetwork;
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_posts_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);
CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_comments_posts
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_comments_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);
CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20),

    PRIMARY KEY (user_id, friend_id),

    CONSTRAINT chk_friend_status
    CHECK (status IN ('pending', 'accepted')),

    CONSTRAINT chk_not_self_friend
    CHECK (user_id <> friend_id),

    CONSTRAINT fk_friends_user
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_friends_friend
    FOREIGN KEY (friend_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);
CREATE TABLE likes (
    user_id INT,
    post_id INT,

    PRIMARY KEY (user_id, post_id),

    CONSTRAINT fk_likes_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_likes_posts
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE
);

-- USERS
INSERT INTO users(username, password, email)
VALUES
('alice', 'pass123', 'alice@gmail.com'),
('bob', 'pass123', 'bob@gmail.com'),
('charlie', 'pass123', 'charlie@gmail.com'),
('david', 'pass123', 'david@gmail.com'),
('emma', 'pass123', 'emma@gmail.com');



-- POSTS
INSERT INTO posts(user_id, content)
VALUES
(1, 'Hello everyone, this is my first post!'),
(2, 'Enjoying MySQL database design today.'),
(3, 'Backend development is fun.'),
(1, 'Learning Stored Procedures in SQL.'),
(4, 'Having coffee while coding ☕');



-- COMMENTS
INSERT INTO comments(post_id, user_id, content)
VALUES
(1, 2, 'Welcome to the network!'),
(1, 3, 'Nice to see you here.'),
(2, 1, 'Database is really interesting.'),
(3, 4, 'Totally agree with you.'),
(5, 5, 'Coffee and coding is perfect combo.');



-- FRIENDS
INSERT INTO friends(user_id, friend_id, status)
VALUES
(1, 2, 'accepted'),
(1, 3, 'accepted'),
(2, 3, 'pending'),
(3, 4, 'accepted'),
(4, 5, 'accepted');

-- LIKES
INSERT INTO likes(user_id, post_id)
VALUES
(1, 2),
(2, 1),
(3, 1),
(4, 3),
(5, 5),
(2, 5),
(3, 2);


CREATE VIEW vw_UserInfo AS
SELECT user_id, username, email, created_at
FROM users;

SELECT * FROM vw_UserInfo;

CREATE OR REPLACE VIEW vw_PostStatistics AS 
SELECT 
    p.post_id, 
    u.username, 
    p.content AS post_content, -- Lấy nội dung bài viết thay vì nội dung comment
    COUNT(DISTINCT l.user_id, l.post_id) AS total_likes, -- Đếm các lượt like duy nhất
    COUNT(DISTINCT c.comment_id) AS total_comment    -- Đếm các comment duy nhất
FROM posts p 
JOIN users u ON p.user_id = u.user_id 
LEFT JOIN comments c ON p.post_id = c.post_id 
LEFT JOIN likes l ON p.post_id = l.post_id 
GROUP BY p.post_id, u.username, p.content;

DROP VIEW vw_PostStatistics;

SELECT *
FROM vw_PostStatistics;
INSERT INTO posts(user_id,content)
VALUES(1,'Test Comment');

SET SQL_SAFE_UPDATES = 0;
SET sql_mode = (SELECT REPLACE(@@sql_mode, 'ONLY_FULL_GROUP_BY', ''));

DELIMITER $$

CREATE PROCEDURE sp_adduser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    DECLARE email_count INT;
    SELECT COUNT(*) INTO email_count
    FROM users
    WHERE email = p_email;

    IF email_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email da duoc su dung';
    ELSE
        INSERT INTO users(username, password, email)
        VALUES (p_username, p_password, p_email);
    END IF;
END $$


CREATE PROCEDURE sp_createpost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT
)
BEGIN
    INSERT INTO posts(user_id, content)
    VALUES (p_user_id, p_content);

    SET p_post_id = LAST_INSERT_ID();
END $$

-- REQ-05: Get Friends (Pagination)
CREATE PROCEDURE sp_getfriends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        u.username,
        u.email
    FROM friends f
    JOIN users u 
        ON u.user_id = f.friend_id
    WHERE f.user_id = p_user_id
      AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END $$
DELIMITER ; 
CALL sp_getfriends();

CREATE INDEX idx_post_created_at
ON posts(created_at);