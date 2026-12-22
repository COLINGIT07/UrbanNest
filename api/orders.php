<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];
$data = json_decode(file_get_contents("php://input"), true);

// ========== CREATE ORDER ==========
if ($method === 'POST' && (!isset($_GET['action']) || $_GET['action'] === 'create')) {
    $user_id = $data['user_id'] ?? 0;
    $items = $data['items'] ?? []; // [{product_id, quantity, price, color}]
    $shipping_address = $data['shipping_address'] ?? '';
    $postcode = $data['postcode'] ?? '';
    $delivery_fee = $data['delivery_fee'] ?? 50;
    $notes = $data['notes'] ?? '';

    if (empty($user_id) || empty($items)) {
        echo json_encode(["success" => false, "message" => "User and items required"]);
        exit;
    }

    $total = 0;
    foreach ($items as $item) {
        $total += $item['price'] * $item['quantity'];
    }
    $total += $delivery_fee;

    $order_number = 'ORD' . date('Ymd') . rand(1000, 9999);

    try {
        $db->beginTransaction();

        $stmt = $db->prepare("INSERT INTO orders (order_number, user_id, total_amount, delivery_fee, shipping_address, postcode, notes, status) 
                              VALUES (?, ?, ?, ?, ?, ?, ?, 'pending')");
        $stmt->execute([$order_number, $user_id, $total, $delivery_fee, $shipping_address, $postcode, $notes]);
        $order_id = $db->lastInsertId();

        $itemStmt = $db->prepare("INSERT INTO order_items (order_id, product_id, quantity, price, color) VALUES (?, ?, ?, ?, ?)");
        foreach ($items as $item) {
            $itemStmt->execute([$order_id, $item['product_id'], $item['quantity'], $item['price'], $item['color'] ?? null]);
            
            // Reduce stock
            $db->prepare("UPDATE products SET stock = stock - ? WHERE id = ?")->execute([$item['quantity'], $item['product_id']]);
        }

        // Initial tracking
        $db->prepare("INSERT INTO order_tracking (order_id, status, description) VALUES (?, 'Order Placed', 'Your order has been received')")
           ->execute([$order_id]);

        // Clear cart
        $db->prepare("DELETE FROM cart WHERE user_id = ?")->execute([$user_id]);

        $db->commit();

        echo json_encode([
            "success" => true,
            "message" => "Order placed successfully",
            "order_id" => $order_id,
            "order_number" => $order_number
        ]);
    } catch (Exception $e) {
        $db->rollBack();
        echo json_encode(["success" => false, "message" => "Order failed: " . $e->getMessage()]);
    }
    exit;
}

// ========== GET ORDERS (Member or Admin) ==========
if ($method === 'GET') {
    $user_id = $_GET['user_id'] ?? null;
    $order_id = $_GET['id'] ?? null;
    $status = $_GET['status'] ?? null;

    if ($order_id) {
        // Single order + items + tracking
        $stmt = $db->prepare("SELECT o.*, u.name as customer_name, u.email as customer_email 
                              FROM orders o JOIN users u ON o.user_id = u.id WHERE o.id = ?");
        $stmt->execute([$order_id]);
        $order = $stmt->fetch();

        if ($order) {
            $items = $db->prepare("SELECT oi.*, p.name, p.image FROM order_items oi 
                                   JOIN products p ON oi.product_id = p.id WHERE oi.order_id = ?");
            $items->execute([$order_id]);
            $order['items'] = $items->fetchAll();

            $tracking = $db->prepare("SELECT * FROM order_tracking WHERE order_id = ? ORDER BY created_at ASC");
            $tracking->execute([$order_id]);
            $order['tracking'] = $tracking->fetchAll();

            echo json_encode(["success" => true, "order" => $order]);
        } else {
            echo json_encode(["success" => false, "message" => "Order not found"]);
        }
        exit;
    }

    $sql = "SELECT o.*, u.name as customer_name FROM orders o 
            JOIN users u ON o.user_id = u.id WHERE 1=1";
    $params = [];

    if ($user_id) {
        $sql .= " AND o.user_id = ?";
        $params[] = $user_id;
    }
    if ($status) {
        $sql .= " AND o.status = ?";
        $params[] = $status;
    }

    $sql .= " ORDER BY o.created_at DESC";

    $stmt = $db->prepare($sql);
    $stmt->execute($params);
    $orders = $stmt->fetchAll();

    echo json_encode(["success" => true, "orders" => $orders]);
    exit;
}

// ========== UPDATE ORDER STATUS (Admin) ==========
if ($method === 'PUT') {
    $order_id = $data['order_id'] ?? 0;
    $status = $data['status'] ?? '';
    $description = $data['description'] ?? '';

    $valid = ['pending', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled'];
    if (!in_array($status, $valid)) {
        echo json_encode(["success" => false, "message" => "Invalid status"]);
        exit;
    }

    $stmt = $db->prepare("UPDATE orders SET status = ? WHERE id = ?");
    $stmt->execute([$status, $order_id]);

    // Add tracking
    $desc = $description ?: ucfirst($status);
    $db->prepare("INSERT INTO order_tracking (order_id, status, description) VALUES (?, ?, ?)")
       ->execute([$order_id, ucfirst($status), $desc]);

    echo json_encode(["success" => true, "message" => "Order status updated"]);
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>