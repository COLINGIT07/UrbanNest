<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];
$data = json_decode(file_get_contents("php://input"), true);

// ========== GET ALL PRODUCTS / FEATURED / BY CATEGORY ==========
if ($method === 'GET') {
    $featured = $_GET['featured'] ?? null;
    $category = $_GET['category_id'] ?? null;
    $id = $_GET['id'] ?? null;
    $search = $_GET['search'] ?? null;

    if ($id) {
        // Single product
        $stmt = $db->prepare("SELECT p.*, c.name as category_name FROM products p 
                              LEFT JOIN categories c ON p.category_id = c.id 
                              WHERE p.id = ?");
        $stmt->execute([$id]);
        $product = $stmt->fetch();
        if ($product) {
            $product['colors'] = json_decode($product['colors'] ?? '[]');
            $product['dimensions'] = json_decode($product['dimensions'] ?? '{}');
            $product['images'] = json_decode($product['images'] ?? '[]');
            echo json_encode(["success" => true, "product" => $product]);
        } else {
            echo json_encode(["success" => false, "message" => "Product not found"]);
        }
        exit;
    }

    $sql = "SELECT p.*, c.name as category_name FROM products p 
            LEFT JOIN categories c ON p.category_id = c.id 
            WHERE p.status = 'active'";
    $params = [];

    if ($featured) {
        $sql .= " AND p.is_featured = 1";
    }
    if ($category) {
        $sql .= " AND p.category_id = ?";
        $params[] = $category;
    }
    if ($search) {
        $sql .= " AND (p.name LIKE ? OR p.description LIKE ?)";
        $params[] = "%$search%";
        $params[] = "%$search%";
    }

    $sql .= " ORDER BY p.created_at DESC";

    $stmt = $db->prepare($sql);
    $stmt->execute($params);
    $products = $stmt->fetchAll();

    foreach ($products as &$p) {
        $p['colors'] = json_decode($p['colors'] ?? '[]');
        $p['dimensions'] = json_decode($p['dimensions'] ?? '{}');
        $p['images'] = json_decode($p['images'] ?? '[]');
    }

    echo json_encode(["success" => true, "products" => $products]);
    exit;
}

// ========== ADD PRODUCT (Admin) ==========
if ($method === 'POST') {
    $name = $data['name'] ?? '';
    $category_id = $data['category_id'] ?? 0;
    $price = $data['price'] ?? 0;
    $stock = $data['stock'] ?? 0;
    $description = $data['description'] ?? '';
    $colors = json_encode($data['colors'] ?? []);
    $dimensions = json_encode($data['dimensions'] ?? []);
    $image = $data['image'] ?? null;
    $model_3d = $data['model_3d'] ?? null;
    $is_featured = $data['is_featured'] ?? 0;
    $is_360_enabled = isset($data['is_360_enabled']) ? ($data['is_360_enabled'] ? 1 : 0) : 1;

    if (empty($name) || empty($category_id) || empty($price)) {
        echo json_encode(["success" => false, "message" => "Name, category and price are required"]);
        exit;
    }

    $stmt = $db->prepare("INSERT INTO products 
        (category_id, name, description, price, stock, image, colors, dimensions, model_3d, is_360_enabled, is_featured)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
    
    if ($stmt->execute([$category_id, $name, $description, $price, $stock, $image, $colors, $dimensions, $model_3d, $is_360_enabled, $is_featured])) {
        echo json_encode(["success" => true, "message" => "Product added successfully", "id" => $db->lastInsertId()]);
    } else {
        echo json_encode(["success" => false, "message" => "Failed to add product"]);
    }
    exit;
}

// ========== UPDATE PRODUCT ==========
if ($method === 'PUT') {
    $id = $data['id'] ?? 0;
    $name = $data['name'] ?? '';
    $category_id = $data['category_id'] ?? 0;
    $price = $data['price'] ?? 0;
    $stock = $data['stock'] ?? 0;
    $description = $data['description'] ?? '';
    $colors = json_encode($data['colors'] ?? []);
    $dimensions = json_encode($data['dimensions'] ?? []);
    $image = $data['image'] ?? null;
    $model_3d = $data['model_3d'] ?? null;
    $status = $data['status'] ?? 'active';
    $is_featured = $data['is_featured'] ?? 0;
    $is_360_enabled = isset($data['is_360_enabled']) ? ($data['is_360_enabled'] ? 1 : 0) : 1;

    $stmt = $db->prepare("UPDATE products SET 
        category_id=?, name=?, description=?, price=?, stock=?, image=?, model_3d=?, colors=?, dimensions=?, status=?, is_360_enabled=?, is_featured=?
        WHERE id=?");
    
    if ($stmt->execute([$category_id, $name, $description, $price, $stock, $image, $model_3d, $colors, $dimensions, $status, $is_360_enabled, $is_featured, $id])) {
        echo json_encode(["success" => true, "message" => "Product updated"]);
    } else {
        echo json_encode(["success" => false, "message" => "Update failed"]);
    }
    exit;
}

// ========== DELETE PRODUCT ==========
if ($method === 'DELETE') {
    $id = $_GET['id'] ?? 0;
    $stmt = $db->prepare("DELETE FROM products WHERE id = ?");
    if ($stmt->execute([$id])) {
        echo json_encode(["success" => true, "message" => "Product deleted"]);
    } else {
        echo json_encode(["success" => false, "message" => "Delete failed"]);
    }
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>