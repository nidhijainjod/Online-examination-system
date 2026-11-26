
package com.mycompany.webapplication2;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.SQLIntegrityConstraintViolationException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet("/RegisterServlet")
public class RegisterServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        String username = trim(request.getParameter("username"));
        String email = trim(request.getParameter("email"));
        String password = request.getParameter("password");
        String confirmPassword = request.getParameter("confirmPassword");

        response.setContentType("text/html;charset=UTF-8");

        if (username.isEmpty() || email.isEmpty()
                || password == null || password.isEmpty()) {
            response.getWriter().println(
                    "<h3>All fields are required.</h3>");
            response.getWriter().println(
                    "<a href='register.html'>Try Again</a>");
            return;
        }

        if (confirmPassword == null || !password.equals(confirmPassword)) {
            response.getWriter().println(
                "<h3>Passwords do not match!</h3>");
            response.getWriter().println(
                "<a href='register.html'>Try Again</a>");
            return;
        }

        String sql = "INSERT INTO users (username, email, password) VALUES (?, ?, ?)";

        try (Connection con = Database.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, username);
            ps.setString(2, email);
            ps.setString(3, password);

            if (ps.executeUpdate() > 0) {
                response.sendRedirect("index.html");
            } else {
                response.getWriter().println(
                    "<h3>Registration Failed!</h3>");
                response.getWriter().println(
                    "<a href='register.html'>Go Back</a>");
            }
        } catch (SQLIntegrityConstraintViolationException e) {
            response.getWriter().println(
                "<h3>Username or email is already in use.</h3>");
            response.getWriter().println(
                "<a href='register.html'>Go Back</a>");
        } catch (SQLException e) {
            getServletContext().log("Registration database operation failed.", e);
            response.getWriter().println(
                "<h3>Registration failed due to a database error.</h3>");
            response.getWriter().println(
                "<a href='register.html'>Go Back</a>");
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
