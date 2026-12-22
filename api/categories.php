<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $stmt = $db->query("SELECT * FROM categories ORDER BY name");
    $categories = $stmt->fetchAll();
    echo json_encode(["success" => true, "categories" => $categories]);
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>