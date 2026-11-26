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
    response.setHeader("Cache-Control", "no-store");

    int examId;
    try {
        examId = Integer.parseInt(request.getParameter("examId"));
    } catch (NumberFormatException ex) {
        response.sendRedirect("dashboard.jsp");
        return;
    }

    String title = null, description = null;
    int duration = 0;
    boolean attempted = false;
    List<String[]> questions = new ArrayList<>(); // id, text, A, B, C, D
    String error = null;

    try (Connection con = Database.getConnection()) {
        try (PreparedStatement ps = con.prepareStatement(
                "SELECT 1 FROM results WHERE username = ? AND exam_id = ?")) {
            ps.setString(1, username);
            ps.setInt(2, examId);
            try (ResultSet rs = ps.executeQuery()) { attempted = rs.next(); }
        }
        if (!attempted) {
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT title, description, duration_minutes FROM exams WHERE id = ? AND status = 'ACTIVE'")) {
                ps.setInt(1, examId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        title = rs.getString("title");
                        description = rs.getString("description");
                        duration = rs.getInt("duration_minutes");
                    }
                }
            }
            if (title != null) {
                // NOTE: correct_option is intentionally NOT selected - grading happens on the server.
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT id, question_text, option_a, option_b, option_c, option_d "
                      + "FROM questions WHERE exam_id = ? ORDER BY id")) {
                    ps.setInt(1, examId);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            questions.add(new String[]{
                                String.valueOf(rs.getInt("id")), rs.getString("question_text"),
                                rs.getString("option_a"), rs.getString("option_b"),
                                rs.getString("option_c"), rs.getString("option_d")});
                        }
                    }
                }
            }
        }
    } catch (SQLException e) {
        application.log("Exam load failed", e);
        error = "Could not load the exam. Please try again later.";
    }

    if (attempted) {
        response.sendRedirect("dashboard.jsp?submitted=already");
        return;
    }
    if (error == null && (title == null || questions.isEmpty())) {
        error = "This exam is not available.";
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <title>Exam</title>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; font-family: Arial, sans-serif; }
        body { background: #f1f2f9; color: #333; }
        .topbar {
            position: sticky; top: 0; z-index: 10;
            background: linear-gradient(135deg, #667eea, #764ba2); color: #fff;
            padding: 14px 40px; display: flex; justify-content: space-between; align-items: center;
            box-shadow: 0 4px 15px rgba(0,0,0,0.15);
        }
        .topbar h1 { font-size: 20px; }
        .timer { background: rgba(255,255,255,0.2); padding: 8px 16px; border-radius: 8px; font-weight: bold; font-size: 18px; }
        .timer.low { background: #e74c3c; }
        .container { max-width: 800px; margin: 28px auto; padding: 0 18px 50px; }
        .desc { color: #777; margin-bottom: 22px; }
        .q { background: #fff; border-radius: 14px; padding: 22px; margin-bottom: 18px; box-shadow: 0 4px 14px rgba(0,0,0,0.07); }
        .q h3 { font-size: 16px; margin-bottom: 14px; line-height: 1.5; }
        .opt { display: block; padding: 11px 14px; border: 1px solid #ddd; border-radius: 8px; margin-bottom: 9px; cursor: pointer; transition: 0.2s; }
        .opt:hover { border-color: #764ba2; background: #f7f4fb; }
        .opt input { margin-right: 10px; }
        .opt:has(input:checked) { border-color: #764ba2; background: #efe9f8; }
        .actions { display: flex; gap: 14px; margin-top: 24px; }
        .btn { flex: 1; padding: 14px; border: none; border-radius: 8px; font-size: 16px; font-weight: bold; cursor: pointer; color: #fff;
               background: linear-gradient(135deg, #667eea, #764ba2); text-align: center; text-decoration: none; }
        .btn.sec { background: #aaa; }
        .error { background: #fff; padding: 35px; border-radius: 14px; text-align: center; }
        .error a { color: #764ba2; font-weight: bold; }
    </style>
</head>
<body>
<% if (error != null) { %>
    <div class="container"><div class="error">
        <h3><%= esc(error) %></h3><br>
        <a href="dashboard.jsp">&larr; Back to Dashboard</a>
    </div></div>
<% } else { %>
    <div class="topbar">
        <h1><%= esc(title) %></h1>
        <div class="timer" id="timer">--:--</div>
    </div>

    <div class="container">
        <p class="desc"><%= esc(description) %></p>

        <form id="examForm" action="SubmitExamServlet" method="post">
            <input type="hidden" name="examId" value="<%= examId %>">

            <% int n = 1; for (String[] q : questions) { %>
            <div class="q">
                <h3><%= n++ %>. <%= esc(q[1]) %></h3>
                <label class="opt"><input type="radio" name="q_<%= q[0] %>" value="A"><%= esc(q[2]) %></label>
                <label class="opt"><input type="radio" name="q_<%= q[0] %>" value="B"><%= esc(q[3]) %></label>
                <label class="opt"><input type="radio" name="q_<%= q[0] %>" value="C"><%= esc(q[4]) %></label>
                <label class="opt"><input type="radio" name="q_<%= q[0] %>" value="D"><%= esc(q[5]) %></label>
            </div>
            <% } %>

            <div class="actions">
                <a class="btn sec" href="dashboard.jsp"
                   onclick="return confirm('Leave the exam without submitting? Your answers will be lost.');">Cancel</a>
                <button class="btn" type="submit" id="submitBtn">Submit Exam</button>
            </div>
        </form>
    </div>

    <script>
        var remaining = <%= duration %> * 60;
        var timerEl = document.getElementById('timer');
        var form = document.getElementById('examForm');
        var submitting = false;

        function render() {
            var m = Math.floor(remaining / 60), s = remaining % 60;
            timerEl.textContent = (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
            if (remaining <= 60) timerEl.className = 'timer low';
        }
        render();
        var tick = setInterval(function () {
            remaining--;
            render();
            if (remaining <= 0) {
                clearInterval(tick);
                submitting = true;
                alert('Time is up! Your exam will be submitted now.');
                form.submit();
            }
        }, 1000);

        form.addEventListener('submit', function (e) {
            if (!submitting && !confirm('Submit your exam now?')) { e.preventDefault(); return; }
            submitting = true;
        });
        window.addEventListener('beforeunload', function (e) {
            if (!submitting) { e.preventDefault(); e.returnValue = ''; }
        });
    </script>
<% } %>
</body>
</html>
