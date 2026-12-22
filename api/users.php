<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];

// Get all members (Admin)
if ($method === 'GET') {
    $role = $_GET['role'] ?? 'member';
    $stmt = $db->prepare("SELECT id, name, email, phone, avatar, postcode, created_at,
                                 (SELECT COUNT(*) FROM orders WHERE user_id = users.id) as total_orders,
                                 (SELECT COALESCE(SUM(total_amount),0) FROM orders WHERE user_id = users.id) as total_spent
                          FROM users WHERE role = ? ORDER BY created_at DESC");
    $stmt->execute([$role]);
    $users = $stmt->fetchAll();
    echo json_encode(["success" => true, "users" => $users]);
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>