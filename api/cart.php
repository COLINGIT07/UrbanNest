<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];
$data = json_decode(file_get_contents("php://input"), true);

// ========== GET CART ==========
if ($method === 'GET') {
    $user_id = $_GET['user_id'] ?? 0;
    $stmt = $db->prepare("SELECT c.*, p.name, p.price, p.image, p.stock 
                          FROM cart c 
                          JOIN products p ON c.product_id = p.id 
                          WHERE c.user_id = ?");
    $stmt->execute([$user_id]);
    $items = $stmt->fetchAll();
    echo json_encode(["success" => true, "cart" => $items]);
    exit;
}

// ========== ADD TO CART ==========
if ($method === 'POST') {
    $user_id = $data['user_id'] ?? 0;
    $product_id = $data['product_id'] ?? 0;
    $quantity = $data['quantity'] ?? 1;
    $color = $data['color'] ?? null;

    // Check if already in cart
    $check = $db->prepare("SELECT id, quantity FROM cart WHERE user_id = ? AND product_id = ? AND (color = ? OR (color IS NULL AND ? IS NULL))");
    $check->execute([$user_id, $product_id, $color, $color]);
    $existing = $check->fetch();

    if ($existing) {
        $newQty = $existing['quantity'] + $quantity;
        $db->prepare("UPDATE cart SET quantity = ? WHERE id = ?")->execute([$newQty, $existing['id']]);
    } else {
        $db->prepare("INSERT INTO cart (user_id, product_id, quantity, color) VALUES (?, ?, ?, ?)")
           ->execute([$user_id, $product_id, $quantity, $color]);
    }

    echo json_encode(["success" => true, "message" => "Added to cart"]);
    exit;
}

// ========== UPDATE QUANTITY ==========
if ($method === 'PUT') {
    $id = $data['id'] ?? 0;
    $quantity = $data['quantity'] ?? 1;

    if ($quantity <= 0) {
        $db->prepare("DELETE FROM cart WHERE id = ?")->execute([$id]);
    } else {
        $db->prepare("UPDATE cart SET quantity = ? WHERE id = ?")->execute([$quantity, $id]);
    }
    echo json_encode(["success" => true, "message" => "Cart updated"]);
    exit;
}

// ========== REMOVE ITEM ==========
if ($method === 'DELETE') {
    $id = $_GET['id'] ?? 0;
    $db->prepare("DELETE FROM cart WHERE id = ?")->execute([$id]);
    echo json_encode(["success" => true, "message" => "Item removed"]);
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>