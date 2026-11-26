package com.mycompany.webapplication2;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.SQLIntegrityConstraintViolationException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 * Grades a submitted exam on the server and stores the result.
 * The correct answers never leave the database/server.
 */
@WebServlet("/SubmitExamServlet")
public class SubmitExamServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        String username = session == null ? null : (String) session.getAttribute("username");
        if (username == null) {
            response.sendRedirect("index.html");
            return;
        }

        int examId;
        try {
            examId = Integer.parseInt(request.getParameter("examId"));
        } catch (NumberFormatException e) {
            response.sendRedirect("dashboard.jsp");
            return;
        }

        String examSql = "SELECT pass_marks FROM exams WHERE id = ? AND status = 'ACTIVE'";
        String questionSql = "SELECT id, correct_option, marks FROM questions WHERE exam_id = ?";
        String insertSql = "INSERT INTO results "
                + "(username, exam_id, score, total_marks, percentage, status) VALUES (?, ?, ?, ?, ?, ?)";

        try (Connection con = Database.getConnection()) {

            int passMarks;
            try (PreparedStatement ps = con.prepareStatement(examSql)) {
                ps.setInt(1, examId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        response.sendRedirect("dashboard.jsp");
                        return;
                    }
                    passMarks = rs.getInt("pass_marks");
                }
            }

            int score = 0;
            int total = 0;
            try (PreparedStatement ps = con.prepareStatement(questionSql)) {
                ps.setInt(1, examId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        int marks = rs.getInt("marks");
                        total += marks;
                        String given = request.getParameter("q_" + rs.getInt("id"));
                        if (given != null && given.equalsIgnoreCase(rs.getString("correct_option"))) {
                            score += marks;
                        }
                    }
                }
            }

            double percentage = total == 0 ? 0 : (score * 100.0) / total;
            String status = score >= passMarks ? "PASS" : "FAIL";

            try (PreparedStatement ps = con.prepareStatement(insertSql)) {
                ps.setString(1, username);
                ps.setInt(2, examId);
                ps.setInt(3, score);
                ps.setInt(4, total);
                ps.setDouble(5, percentage);
                ps.setString(6, status);
                ps.executeUpdate();
            }

            response.sendRedirect("dashboard.jsp?submitted=1");

        } catch (SQLIntegrityConstraintViolationException e) {
            // UNIQUE (username, exam_id): the exam was already attempted
            response.sendRedirect("dashboard.jsp?submitted=already");
        } catch (SQLException e) {
            getServletContext().log("Exam submission failed.", e);
            response.setContentType("text/html;charset=UTF-8");
            response.getWriter().println("<h3>Could not submit the exam due to a database error.</h3>");
            response.getWriter().println("<a href='dashboard.jsp'>Back to Dashboard</a>");
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect("dashboard.jsp");
    }
}
