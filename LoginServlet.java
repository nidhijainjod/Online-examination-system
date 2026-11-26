
package com.mycompany.webapplication2;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        String username = trim(request.getParameter("username"));
        String password = request.getParameter("password");

        if (username.isEmpty() || password == null || password.isEmpty()) {
            response.setContentType("text/html;charset=UTF-8");
            response.getWriter().println(
                "<h2>Username and password are required.</h2>");
            response.getWriter().println(
                "<a href='index.html'>Try Again</a>");
            return;
        }

        String sql = "SELECT username FROM users WHERE username = ? AND password = ?";

        try (Connection con = Database.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, username);
            ps.setString(2, password);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    HttpSession session = request.getSession();
                    session.setAttribute("username", rs.getString("username"));
                    response.sendRedirect("dashboard.jsp");
                } else {
                    response.setContentType("text/html;charset=UTF-8");
                    response.getWriter().println(
                        "<h2>Invalid Username or Password!</h2>");
                    response.getWriter().println(
                        "<a href='index.html'>Try Again</a>");
                }
            }
        } catch (SQLException e) {
            getServletContext().log("Login database operation failed.", e);
            response.setContentType("text/html;charset=UTF-8");
            response.getWriter().println(
                "<h3>Login failed due to a database error.</h3>");
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
