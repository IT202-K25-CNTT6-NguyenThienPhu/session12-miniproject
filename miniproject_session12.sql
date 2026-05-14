-- SRS
CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;


-- Bảng Users (3.1)
CREATE TABLE IF NOT EXISTS users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO users (username, password, email) VALUES 
('tan_duy', 'hashed_pass_1', 'duy@example.com'),
('nguyen_a', 'hashed_pass_2', 'a@example.com'),
('tran_b', 'hashed_pass_3',   'b@example.com');

-- Bảng Posts (3.2)
CREATE TABLE IF NOT EXISTS posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO posts (user_id, content) VALUES 
(1, 'Chào mừng đến với mạng xã hội của Duy!'),
(2, 'Hôm nay trời đẹp quá, đi học SQL thôi.');

-- Bảng Comments (3.3)
CREATE TABLE IF NOT EXISTS comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO comments (post_id, user_id, content) VALUES 
(1, 2, 'Bài viết rất hữu ích Duy ơi!'),
(2, 1, 'Đồng ý với bạn A nhé.');

-- Bảng Friends (3.4)
CREATE TABLE IF NOT EXISTS friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);
INSERT INTO friends (user_id, friend_id, status) VALUES 
(1, 2, 'accepted'), 
(2, 3, 'accepted') ,
(1, 3, 'pending');

-- Bảng Likes (3.5)
CREATE TABLE IF NOT EXISTS likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);
INSERT INTO likes (user_id, post_id) VALUES (2, 1), (3, 1), (1, 2);



-- REQ-06: Index cho Newsfeed
CREATE   INDEX idx_post_created_at ON posts(created_at);

-- REQ-01: View hồ sơ an toàn (không password)
CREATE VIEW vw_UserInfo AS
SELECT user_id, username, email, created_at FROM users;

-- REQ-02: View thống kê tương tác
CREATE VIEW vw_PostStatistics AS
SELECT 
    p.post_id, p.content, u.username AS author_name,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id)    AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
GROUP BY p.post_id;

-- 4. DINH NGHIA THU TUC LUU TRU (REQ-03 -> REQ-05)

-- REQ-03: Thủ tục Đăng ký
DELIMITER //
CREATE PROCEDURE sp_RegisterUser(IN p_user VARCHAR(50), IN p_pass VARCHAR(255), IN p_mail VARCHAR(100))
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_mail) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users   (username, password, email) VALUES (p_user, p_pass, p_mail);
    END IF;
END //

-- REQ-04: Thủ tục Đăng bài
CREATE PROCEDURE sp_CreatePost(IN p_uid INT, IN p_con TEXT, OUT p_pid INT)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_uid, p_con);
    SET p_pid = LAST_INSERT_ID();
END //

-- REQ-05: Thủ tục Lấy bạn bè phân trang
CREATE PROCEDURE sp_GetFriendsPaged(IN p_uid INT, IN p_lim INT, IN p_off INT)
BEGIN
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_uid AND f.status = 'accepted'
    LIMIT p_lim OFFSET p_off;
END //
DELIMITER ;

-- 5. GOI THU TUC VA TRUY VAN KIEM TRA (EXECUTION)

-- Gọi REQ-03: Đăng ký user mới
CALL sp_RegisterUser('nguyen_van_c', 'secure_pass_99', 'vanc@example.com');



-- Gọi REQ-04: Đăng bài và lấy ID bài viết vừa tạo
CALL sp_CreatePost(1, 'Nội dung bài viết mới từ thủ tục', @new_post_id);
SELECT @new_post_id AS LastCreatedPostID;

-- Gọi REQ-05: Lấy danh sách bạn bè của Duy (user_id=1), lấy 2 người đầu tiên
CALL sp_GetFriendsPaged(1, 2, 0)  ;

-- Kiểm tra View thống kê
SELECT *   FROM vw_PostStatistics;

-- Kiểm tra View bảo mật
SELECT * FROM vw_UserInfo;





-- =============================================================================
-- MINIPROJECT
-- =============================================================================


ALTER TABLE posts ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT FALSE;


-- 2. THIẾT LẬP CHỈ MỤC (INDEX)
-- REQ: Tối ưu hóa truy vấn bài viết mới nhất
CREATE INDEX idx_posts_created_at ON posts(created_at);


-- 3. KHỞI TẠO DỮ LIỆU GIẢ LẬP (MOCK DATA)
-- Đảm bảo có ít nhất 3 người dùng, 3 bài viết và các tương tác

-- Dữ liệu mẫu Users
INSERT INTO users (username, password, email) VALUES 
('tan_duy', 'pass123', 'duy@example.com'),
('nguyen_a', 'pass456', 'a@example.com'),
('tran_b', 'pass789', 'b@example.com');

-- Dữ liệu mẫu Posts (bao gồm bài viết đã xóa mềm)
INSERT INTO posts (user_id, content, is_deleted) VALUES 
(1, 'Nội dung bài viết số 1 của Duy', FALSE),
(2, 'Nội dung bài viết số 2 của A', FALSE),
(3, 'Nội dung bài viết đã bị xóa mềm', TRUE);

-- Dữ liệu mẫu Tương tác (Like, Comment, Friend)
INSERT INTO likes (user_id, post_id) VALUES (2, 1), (3, 1), (1, 2);
INSERT INTO comments (post_id, user_id, content) VALUES (1, 2, 'Bài viết hay lắm!');
INSERT INTO friends (user_id, friend_id, status) VALUES (1, 2, 'accepted'), (2, 3, 'accepted');


-- 4. TRIỂN KHAI CÁC KHUNG NHÌN (VIEWS)

-- Chức năng 1: view_user_info (Hồ sơ an toàn)
-- Loại bỏ cột password để bảo mật thông tin nhạy cảm
CREATE OR REPLACE VIEW view_user_info AS
SELECT user_id, username, email, created_at 
FROM users;

-- Chức năng 2: view_post_statistics (Báo cáo thống kê)
-- Thống kê Like, Comment và chỉ hiện bài viết chưa bị xóa
CREATE OR REPLACE VIEW view_post_statistics AS
SELECT 
    p.post_id, 
    p.content, 
    u.username AS author_name,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE -- Chỉ hiển thị bài viết chưa xóa
GROUP BY p.post_id;


-- 5. TRIỂN KHAI CÁC THỦ TỤC LƯU TRỮ (STORED PROCEDURES)

-- Chức năng 3: sp_add_user (Đăng ký tài khoản)
DELIMITER //
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50), 
    IN p_password VARCHAR(255), 
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users (username, password, email) VALUES (p_username, p_password, p_email);
    END IF;
END //

-- Chức năng 4: sp_create_post (Đăng bài & Lấy ID trả về)
CREATE PROCEDURE sp_create_post(
    IN p_user_id INT, 
    IN p_content TEXT, 
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_user_id, p_content);
    SET p_new_post_id = LAST_INSERT_ID(); -- Trả về ID vừa tạo để điều hướng
END //

-- Chức năng 5: sp_get_friends (Danh sách bạn bè phân trang)
CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT, 
    IN p_limit INT, 
    IN p_offset INT
)
BEGIN
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_user_id AND f.status = 'accepted' -- Chỉ lấy trạng thái accepted
    LIMIT p_limit OFFSET p_offset; -- Phục vụ tính năng cuộn trang
END //
DELIMITER ;


-- 6. LỆNH GỌI THỬ NGHIỆM

-- Đăng ký user mới
CALL sp_add_user('nguyen_van_c', 'hashed_pass', 'vanc@example.com');

-- Tạo bài viết mới và lấy ID
CALL sp_create_post(1, 'Bài viết mới từ Mini Project', @new_id);
SELECT @new_id;

-- Lấy danh sách bạn bè (Trang 1, lấy 2 người)
CALL sp_get_friends(1, 2, 0);

-- Kiểm tra thống kê
SELECT * FROM view_post_statistics;