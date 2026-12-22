<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();
$method = $_SERVER['REQUEST_METHOD'];
$data = json_decode(file_get_contents("php://input"), true);

// ========== LOGIN ==========
if ($method === 'POST' && isset($_GET['action']) && $_GET['action'] === 'login') {
    $email = $data['email'] ?? '';
    $password = $data['password'] ?? '';
    $role = $data['role'] ?? 'member'; // member or admin

    if (empty($email) || empty($password)) {
        echo json_encode(["success" => false, "message" => "Email and password required"]);
        exit;
    }

    $stmt = $db->prepare("SELECT * FROM users WHERE email = ? AND role = ?");
    $stmt->execute([$email, $role]);
    $user = $stmt->fetch();

    if ($user && password_verify($password, $user['password'])) {
        // Remove password before sending
        unset($user['password']);
        echo json_encode([
            "success" => true,
            "message" => "Login successful",
            "user" => $user,
            "token" => base64_encode($user['id'] . "|" . $user['email'] . "|" . time()) // simple token
        ]);
    } else {
        echo json_encode(["success" => false, "message" => "Invalid email or password"]);
    }
    exit;
}

// ========== REGISTER (Member only) ==========
if ($method === 'POST' && isset($_GET['action']) && $_GET['action'] === 'register') {
    $name = $data['name'] ?? '';
    $email = $data['email'] ?? '';
    $password = $data['password'] ?? '';
    $phone = $data['phone'] ?? null;

    if (empty($name) || empty($email) || empty($password)) {
        echo json_encode(["success" => false, "message" => "Name, email and password required"]);
        exit;
    }

    // Check if email exists
    $check = $db->prepare("SELECT id FROM users WHERE email = ?");
    $check->execute([$email]);
    if ($check->fetch()) {
        echo json_encode(["success" => false, "message" => "Email already registered"]);
        exit;
    }

    $hashed = password_hash($password, PASSWORD_BCRYPT);
    $stmt = $db->prepare("INSERT INTO users (name, email, password, phone, role) VALUES (?, ?, ?, ?, 'member')");
    
    if ($stmt->execute([$name, $email, $hashed, $phone])) {
        $userId = $db->lastInsertId();
        echo json_encode([
            "success" => true,
            "message" => "Registration successful",
            "user" => [
                "id" => $userId,
                "name" => $name,
                "email" => $email,
                "role" => "member"
            ]
        ]);
    } else {
        echo json_encode(["success" => false, "message" => "Registration failed"]);
    }
    exit;
}

// ========== GET PROFILE ==========
if ($method === 'GET' && isset($_GET['action']) && $_GET['action'] === 'profile') {
    $userId = $_GET['user_id'] ?? 0;
    $stmt = $db->prepare("SELECT id, name, email, phone, role, avatar, address, postcode, created_at FROM users WHERE id = ?");
    $stmt->execute([$userId]);
    $user = $stmt->fetch();

    if ($user) {
        echo json_encode(["success" => true, "user" => $user]);
    } else {
        echo json_encode(["success" => false, "message" => "User not found"]);
    }
    exit;
}

echo json_encode(["success" => false, "message" => "Invalid request"]);
?>