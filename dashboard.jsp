<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, java.util.*, com.mycompany.webapplication2.Database"%>
<%!
    private static String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }
%>
<%
    String username = (String) session.getAttribute("username");
    if (username == null) {
        response.sendRedirect("index.html");
        return;
    }
    response.setHeader("Cache-Control", "no-store"); // back button after logout shows nothing

    List<Map<String, Object>> available = new ArrayList<>();
    List<Map<String, Object>> history = new ArrayList<>();
    String error = null;

    String availableSql =
        "SELECT e.id, e.title, e.description, e.duration_minutes, e.total_marks, e.pass_marks, "
      + "       (SELECT COUNT(*) FROM questions q WHERE q.exam_id = e.id) AS question_count "
      + "FROM exams e "
      + "WHERE e.status = 'ACTIVE' "
      + "  AND NOT EXISTS (SELECT 1 FROM results r WHERE r.exam_id = e.id AND r.username = ?) "
      + "ORDER BY e.id";

    String historySql =
        "SELECT r.id, e.title, r.score, r.total_marks, r.percentage, r.status, r.attempted_at "
      + "FROM results r JOIN exams e ON e.id = r.exam_id "
      + "WHERE r.username = ? ORDER BY r.attempted_at DESC";

    try (Connection con = Database.getConnection()) {
        try (PreparedStatement ps = con.prepareStatement(availableSql)) {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new HashMap<>();
                    m.put("id", rs.getInt("id"));
                    m.put("title", rs.getString("title"));
                    m.put("description", rs.getString("description"));
                    m.put("duration", rs.getInt("duration_minutes"));
                    m.put("total", rs.getInt("total_marks"));
                    m.put("pass", rs.getInt("pass_marks"));
                    m.put("questions", rs.getInt("question_count"));
                    available.add(m);
                }
            }
        }
        try (PreparedStatement ps = con.prepareStatement(historySql)) {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new HashMap<>();
                    m.put("title", rs.getString("title"));
                    m.put("score", rs.getInt("score"));
                    m.put("total", rs.getInt("total_marks"));
                    m.put("percentage", rs.getDouble("percentage"));
                    m.put("status", rs.getString("status"));
                    m.put("date", rs.getTimestamp("attempted_at"));
                    history.add(m);
                }
            }
        }
    } catch (SQLException e) {
        application.log("Dashboard query failed", e);
        error = "Could not load exams right now. Please try again later.";
    }

    int passed = 0;
    double sum = 0;
    for (Map<String, Object> h : history) {
        if ("PASS".equals(h.get("status"))) passed++;
        sum += (Double) h.get("percentage");
    }
    String avg = history.isEmpty() ? "-" : String.format("%.0f%%", sum / history.size());
    String submitted = request.getParameter("submitted");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <title>Dashboard</title>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; font-family: Arial, sans-serif; }
        body { background: #f1f2f9; color: #333; min-height: 100vh; }

        .topbar {
            background: linear-gradient(135deg, #667eea, #764ba2);
            color: #fff; padding: 18px 40px;
            display: flex; justify-content: space-between; align-items: center;
            box-shadow: 0 4px 15px rgba(0,0,0,0.15);
        }
        .topbar h1 { font-size: 22px; }
        .topbar .user { display: flex; align-items: center; gap: 18px; font-size: 15px; }
        .logout {
            background: rgba(255,255,255,0.2); color: #fff; text-decoration: none;
            padding: 9px 18px; border-radius: 8px; font-weight: bold; transition: 0.3s;
        }
        .logout:hover { background: rgba(255,255,255,0.35); }

        .container { max-width: 1150px; margin: 30px auto; padding: 0 20px; }

        .alert { padding: 14px 18px; border-radius: 10px; margin-bottom: 22px; font-size: 14px; }
        .alert.ok { background: #e6f7ee; color: #1b7a46; }
        .alert.err { background: #fdeaea; color: #b3261e; }

        .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 18px; margin-bottom: 35px; }
        .stat { background: #fff; border-radius: 14px; padding: 22px; box-shadow: 0 4px 14px rgba(0,0,0,0.07); }
        .stat .num { font-size: 32px; font-weight: bold; color: #764ba2; }
        .stat .lbl { color: #888; font-size: 13px; margin-top: 4px; }

        h2.section { font-size: 20px; margin: 10px 0 18px; color: #444; }

        .cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 22px; margin-bottom: 40px; }
        .card {
            background: #fff; border-radius: 15px; padding: 24px;
            box-shadow: 0 6px 20px rgba(0,0,0,0.08); transition: 0.3s;
            display: flex; flex-direction: column; border-top: 5px solid #667eea;
        }
        .card:hover { transform: translateY(-5px); box-shadow: 0 12px 28px rgba(118,75,162,0.25); }
        .card.pass { border-top-color: #2ecc71; }
        .card.fail { border-top-color: #e74c3c; }
        .card h3 { font-size: 18px; margin-bottom: 8px; }
        .card p.desc { color: #777; font-size: 14px; line-height: 1.5; margin-bottom: 16px; flex: 1; }
        .meta { display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 18px; }
        .chip { background: #eef0ff; color: #5a52c9; border-radius: 20px; padding: 5px 12px; font-size: 12px; font-weight: bold; }

        .btn {
            display: block; text-align: center; text-decoration: none; color: #fff;
            background: linear-gradient(135deg, #667eea, #764ba2);
            padding: 12px; border-radius: 8px; font-weight: bold; transition: 0.3s;
        }
        .btn:hover { opacity: 0.9; }

        .score-row { display: flex; align-items: baseline; justify-content: space-between; margin-bottom: 12px; }
        .score { font-size: 30px; font-weight: bold; }
        .badge { padding: 5px 14px; border-radius: 20px; font-size: 12px; font-weight: bold; color: #fff; }
        .badge.pass { background: #2ecc71; }
        .badge.fail { background: #e74c3c; }
        .bar { height: 8px; background: #eee; border-radius: 6px; overflow: hidden; margin-bottom: 12px; }
        .bar span { display: block; height: 100%; background: linear-gradient(90deg, #667eea, #764ba2); }
        .date { color: #999; font-size: 12px; }

        .empty { background: #fff; border-radius: 14px; padding: 35px; text-align: center; color: #999; margin-bottom: 40px; box-shadow: 0 4px 14px rgba(0,0,0,0.05); }

        @media (max-width: 600px) { .topbar { padding: 14px 18px; } }
    </style>
</head>
<body>

<div class="topbar">
    <h1>Online Exams</h1>
    <div class="user">
        <span>Welcome, <strong><%= esc(username) %></strong></span>
        <a class="logout" href="LogoutServlet">Logout</a>
    </div>
</div>

<div class="container">

    <% if ("1".equals(submitted)) { %>
        <div class="alert ok">Exam submitted successfully! Your result is shown under Exam History.</div>
    <% } else if ("already".equals(submitted)) { %>
        <div class="alert err">You have already attempted that exam.</div>
    <% } %>
    <% if (error != null) { %>
        <div class="alert err"><%= esc(error) %></div>
    <% } %>

    <div class="stats">
        <div class="stat"><div class="num"><%= available.size() %></div><div class="lbl">Available Exams</div></div>
        <div class="stat"><div class="num"><%= history.size() %></div><div class="lbl">Exams Attended</div></div>
        <div class="stat"><div class="num"><%= passed %></div><div class="lbl">Exams Passed</div></div>
        <div class="stat"><div class="num"><%= avg %></div><div class="lbl">Average Score</div></div>
    </div>

    <h2 class="section">Available Exams</h2>
    <% if (available.isEmpty()) { %>
        <div class="empty">No exams available right now.</div>
    <% } else { %>
    <div class="cards">
        <% for (Map<String, Object> e : available) { %>
        <div class="card">
            <h3><%= esc((String) e.get("title")) %></h3>
            <p class="desc"><%= esc((String) e.get("description")) %></p>
            <div class="meta">
                <span class="chip"><%= e.get("questions") %> Questions</span>
                <span class="chip"><%= e.get("duration") %> min</span>
                <span class="chip"><%= e.get("total") %> Marks</span>
                <span class="chip">Pass: <%= e.get("pass") %></span>
            </div>
            <a class="btn" href="exam.jsp?examId=<%= e.get("id") %>"
               onclick="return confirm('Start this exam now? The timer begins immediately and you can attempt it only once.');">Start Exam</a>
        </div>
        <% } %>
    </div>
    <% } %>

    <h2 class="section">Exam History</h2>
    <% if (history.isEmpty()) { %>
        <div class="empty">You haven't attended any exams yet.</div>
    <% } else { %>
    <div class="cards">
        <% for (Map<String, Object> h : history) {
               boolean ok = "PASS".equals(h.get("status")); %>
        <div class="card <%= ok ? "pass" : "fail" %>">
            <h3><%= esc((String) h.get("title")) %></h3>
            <div class="score-row">
                <span class="score"><%= h.get("score") %> / <%= h.get("total") %></span>
                <span class="badge <%= ok ? "pass" : "fail" %>"><%= ok ? "PASSED" : "FAILED" %></span>
            </div>
            <div class="bar"><span style="width:<%= String.format("%.0f", (Double) h.get("percentage")) %>%"></span></div>
            <div class="date"><%= String.format("%.1f", (Double) h.get("percentage")) %>% &middot; <%= h.get("date") %></div>
        </div>
        <% } %>
    </div>
    <% } %>

</div>
</body>
</html>
