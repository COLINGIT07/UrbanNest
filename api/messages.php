<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];
$data = json_decode(file_get_contents("php://input"), true);

// ========== SEND MESSAGE ==========
if ($method === 'POST') {
    $sender_id = $data['sender_id'] ?? 0;
    $receiver_id = $data['receiver_id'] ?? 0;
    $message = $data['message'] ?? '';

    if (empty($sender_id) || empty($receiver_id) || empty($message)) {
        echo json_encode(["success" => false, "message" => "Missing required fields"]);
        exit;
    }

    $stmt = $db->prepare("INSERT INTO messages (sender_id, receiver_id, message) VALUES (?, ?, ?)");
    if ($stmt->execute([$sender_id, $receiver_id, $message])) {
        echo json_encode(["success" => true, "message" => "Message sent", "id" => $db->lastInsertId()]);
    } else {
        echo json_encode(["success" => false, "message" => "Failed to send"]);
    }
    exit;
}

// ========== GET CONVERSATION ==========
if ($method === 'GET' && isset($_GET['user1']) && isset($_GET['user2'])) {
    $user1 = $_GET['user1'];
    $user2 = $_GET['user2'];

    $stmt = $db->prepare("SELECT m.*, 
                                 s.name as sender_name, 
                                 r.name as receiver_name
                          FROM messages m
                          JOIN users s ON m.sender_id = s.id
                          JOIN users r ON m.receiver_id = r.id
                          WHERE (m.sender_id = ? AND m.receiver_id = ?) 
                             OR (m.sender_id = ? AND m.receiver_id = ?)
                          ORDER BY m.created_at ASC");
    $stmt->execute([$user1, $user2, $user2, $user1]);
    $messages = $stmt->fetchAll();

    // Mark as read
    $db->prepare("UPDATE messages SET is_read = 1 
                  WHERE receiver_id = ? AND sender_id = ? AND is_read = 0")
       ->execute([$user1, $user2]);

    echo json_encode(["success" => true, "messages" => $messages]);
    exit;
}

// ========== GET INBOX (Admin - list of conversations) ==========
if ($method === 'GET' && isset($_GET['admin_id'])) {
    $admin_id = $_GET['admin_id'];

    $stmt = $db->prepare("
        SELECT 
            u.id as user_id,
            u.name,
            u.email,
            u.avatar,
            (SELECT message FROM messages 
             WHERE (sender_id = u.id AND receiver_id = ?) OR (sender_id = ? AND receiver_id = u.id)
             ORDER BY created_at DESC LIMIT 1) as last_message,
            (SELECT created_at FROM messages 
             WHERE (sender_id = u.id AND receiver_id = ?) OR (sender_id = ? AND receiver_id = u.id)
             ORDER BY created_at DESC LIMIT 1) as last_time,
            (SELECT COUNT(*) FROM messages 
             WHERE sender_id = u.id AND receiver_id = ? AND is_read = 0) as unread_count
        FROM users u
        WHERE u.role = 'member' 
          AND u.id IN (
              SELECT DISTINCT sender_id FROM messages WHERE receiver_id = ?
              UNION
              SELECT DISTINCT receiver_id FROM messages WHERE sender_id = ?
          )
        ORDER BY last_time DESC
    ");
    $stmt->execute([$admin_id, $admin_id, $admin_id, $admin_id, $admin_id, $admin_id, $admin_id]);
    $conversations = $stmt->fetchAll();

    echo json_encode(["success" => true, "conversations" => $conversations]);
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>