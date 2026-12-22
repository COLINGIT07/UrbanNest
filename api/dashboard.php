<?php
require_once '../config/cors.php';
require_once '../config/database.php';

$db = (new Database())->getConnection();

// Admin Dashboard Stats
$totalOrders = $db->query("SELECT COUNT(*) as total FROM orders")->fetch()['total'];
$totalMembers = $db->query("SELECT COUNT(*) as total FROM users WHERE role='member'")->fetch()['total'];
$totalProducts = $db->query("SELECT COUNT(*) as total FROM products")->fetch()['total'];
$salesThisMonth = $db->query("SELECT COALESCE(SUM(total_amount),0) as total FROM orders 
                              WHERE MONTH(created_at) = MONTH(CURRENT_DATE()) 
                              AND YEAR(created_at) = YEAR(CURRENT_DATE())")->fetch()['total'];

// Recent orders
$recent = $db->query("SELECT o.order_number, o.total_amount, o.status, o.created_at, u.name as customer_name
                      FROM orders o JOIN users u ON o.user_id = u.id
                      ORDER BY o.created_at DESC LIMIT 5")->fetchAll();

// Simple monthly sales for chart (last 6 months)
$salesChart = $db->query("SELECT DATE_FORMAT(created_at, '%b') as month, SUM(total_amount) as total
                          FROM orders 
                          WHERE created_at >= DATE_SUB(CURRENT_DATE(), INTERVAL 6 MONTH)
                          GROUP BY YEAR(created_at), MONTH(created_at)
                          ORDER BY YEAR(created_at), MONTH(created_at)")->fetchAll();

echo json_encode([
    "success" => true,
    "stats" => [
        "total_orders" => (int)$totalOrders,
        "total_members" => (int)$totalMembers,
        "total_products" => (int)$totalProducts,
        "sales_this_month" => (float)$salesThisMonth
    ],
    "recent_orders" => $recent,
    "sales_chart" => $salesChart
]);
?>