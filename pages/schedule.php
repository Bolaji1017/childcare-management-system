<?php
require '../includes/auth.php';
require '../includes/db.php';
require_role(['admin', 'staff']);

$role   = $_SESSION['role'];
$userId = (int)$_SESSION['user_id'];

if (empty($_SESSION['csrf'])) {
    $_SESSION['csrf'] = bin2hex(random_bytes(32));
}

$message = '';
$error   = '';

// Small helper: run a prepared query and return all rows
function fetch_all(PDO $pdo, string $sql, array $params = []): array {
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    return $stmt->fetchAll();
}

// A staff member is limited to their own homeroom
$myRoom = null;
if ($role === 'staff') {
    $stmt = $pdo->prepare('SELECT homeroom_id FROM staff WHERE staff_id = ?');
    $stmt->execute([$userId]);
    $myRoom = $stmt->fetchColumn();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if (!hash_equals($_SESSION['csrf'], $_POST['csrf'] ?? '')) {
        $error = 'Invalid request. Reload the page and try again.';
    } elseif ($role === 'admin' && $action === 'reassign') {
        $staffId  = filter_var($_POST['staff_id'] ?? '', FILTER_VALIDATE_INT);
        $homeroom = filter_var($_POST['homeroom_id'] ?? '', FILTER_VALIDATE_INT);

        if ($staffId === false || $homeroom === false) {
            $error = 'Choose a staff member and a homeroom.';
        } else {
            try {
                $stmt = $pdo->prepare('UPDATE staff SET homeroom_id = ? WHERE staff_id = ?');
                $stmt->execute([$homeroom, $staffId]);
                $message = 'Assignment saved.';
            } catch (PDOException $e) {
                error_log($e->getMessage());
                $error = 'Could not save the assignment. Check that the homeroom exists.';
            }
        }
    } else {
        $error = 'Action not allowed.';
    }
}

// Load only what this user may see
$rooms = $staffRows = $childRows = [];
if ($role === 'staff') {
    if ($myRoom !== false && $myRoom !== null) {
        $rooms     = fetch_all($pdo, 'SELECT homeroom_id, capacity FROM homeroom WHERE homeroom_id = ?', [$myRoom]);
        $staffRows = fetch_all($pdo, 'SELECT staff_id, homeroom_id, name, email, phone_number FROM staff WHERE homeroom_id = ? ORDER BY name', [$myRoom]);
        $childRows = fetch_all($pdo, 'SELECT e.homeroom_id, c.name, c.age FROM enrollment e JOIN child c ON c.child_id = e.child_id WHERE e.homeroom_id = ? ORDER BY c.name', [$myRoom]);
    }
} else {
    $rooms     = fetch_all($pdo, 'SELECT homeroom_id, capacity FROM homeroom ORDER BY homeroom_id');
    $staffRows = fetch_all($pdo, 'SELECT staff_id, homeroom_id, name, email, phone_number FROM staff ORDER BY name');
    $childRows = fetch_all($pdo, 'SELECT e.homeroom_id, c.name, c.age FROM enrollment e JOIN child c ON c.child_id = e.child_id ORDER BY c.name');
}

// Group the rows by homeroom
$staffByRoom = [];
foreach ($staffRows as $s) {
    $staffByRoom[$s['homeroom_id']][] = $s;
}
$childrenByRoom = [];
foreach ($childRows as $c) {
    $childrenByRoom[$c['homeroom_id']][] = $c;
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Staff Schedule</title>
    <link rel="stylesheet" href="../css/style.css">
</head>
<body>
<header><h1>Staff Schedule</h1></header>
<main>
    <p><a href="home.php">Back to home</a></p>

    <?php if ($message !== ''): ?>
        <p style="color:#1b6e2f;"><?= htmlspecialchars($message) ?></p>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <p style="color:#b00020;"><?= htmlspecialchars($error) ?></p>
    <?php endif; ?>

    <?php if ($role === 'admin'): ?>
        <h2>Assign staff to a homeroom</h2>
        <form method="post" action="schedule.php">
            <input type="hidden" name="csrf" value="<?= htmlspecialchars($_SESSION['csrf']) ?>">
            <input type="hidden" name="action" value="reassign">
            <p>
                <label>Staff member
                    <select name="staff_id" required>
                        <?php foreach ($staffRows as $s): ?>
                            <option value="<?= (int)$s['staff_id'] ?>"><?= htmlspecialchars($s['name']) ?></option>
                        <?php endforeach; ?>
                    </select>
                </label>
            </p>
            <p>
                <label>Homeroom
                    <select name="homeroom_id" required>
                        <?php foreach ($rooms as $r): ?>
                            <option value="<?= (int)$r['homeroom_id'] ?>">Room <?= (int)$r['homeroom_id'] ?></option>
                        <?php endforeach; ?>
                    </select>
                </label>
            </p>
            <button type="submit">Save assignment</button>
        </form>
    <?php endif; ?>

    <?php if (!$rooms): ?>
        <p>You are not assigned to a homeroom yet. Ask an administrator.</p>
    <?php endif; ?>

    <?php foreach ($rooms as $r):
        $rid      = $r['homeroom_id'];
        $roomStaff = $staffByRoom[$rid] ?? [];
        $roomKids  = $childrenByRoom[$rid] ?? [];
    ?>
        <h2>Room <?= (int)$rid ?>
            (<?= count($roomKids) ?>/<?= (int)$r['capacity'] ?> children)</h2>

        <h3>Staff</h3>
        <?php if (!$roomStaff): ?>
            <p>No staff assigned.</p>
        <?php else: ?>
            <table>
                <tr>
                    <th>Name</th><th>Email</th>
                    <?php if ($role === 'admin'): ?><th>Phone</th><?php endif; ?>
                </tr>
                <?php foreach ($roomStaff as $s): ?>
                    <tr>
                        <td><?= htmlspecialchars($s['name']) ?></td>
                        <td><?= htmlspecialchars($s['email']) ?></td>
                        <?php if ($role === 'admin'): ?>
                            <td><?= htmlspecialchars($s['phone_number']) ?></td>
                        <?php endif; ?>
                    </tr>
                <?php endforeach; ?>
            </table>
        <?php endif; ?>

        <h3>Children</h3>
        <?php if (!$roomKids): ?>
            <p>No children enrolled.</p>
        <?php else: ?>
            <table>
                <tr><th>Name</th><th>Age</th></tr>
                <?php foreach ($roomKids as $c): ?>
                    <tr>
                        <td><?= htmlspecialchars($c['name']) ?></td>
                        <td><?= (int)$c['age'] ?></td>
                    </tr>
                <?php endforeach; ?>
            </table>
        <?php endif; ?>
    <?php endforeach; ?>
</main>
</body>
</html>