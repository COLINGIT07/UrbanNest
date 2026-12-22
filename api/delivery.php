<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET' && isset($_GET['postcode'])) {
    $postcode = $_GET['postcode'];
    $prefix = substr($postcode, 0, 2); // first 2 digits

    $stmt = $db->prepare("SELECT * FROM delivery_zones WHERE postcode_prefix = ? AND is_available = 1 LIMIT 1");
    $stmt->execute([$prefix]);
    $zone = $stmt->fetch();

    if ($zone) {
        echo json_encode([
            "success" => true,
            "available" => true,
            "area" => $zone['area_name'],
            "delivery_fee" => (float)$zone['delivery_fee'],
            "estimated_days" => $zone['estimated_days'],
            "message" => "Delivery Available!"
        ]);
    } else {
        echo json_encode([
            "success" => true,
            "available" => false,
            "message" => "Sorry, we currently do not deliver to this postcode."
        ]);
    }
    exit;
}

echo json_encode(["success" => false, "message" => "Postcode required"]);
?>