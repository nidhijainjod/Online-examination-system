package com.mycompany.webapplication2;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public final class Database {

    private static final String DEFAULT_URL =
            "jdbc:mysql://localhost:3306/online_exams"
            + "?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC";
    private static final String DEFAULT_USER = "root";
    private static final String DEFAULT_PASSWORD = "Chinu@123";

    private Database() {
    }

    public static Connection getConnection() throws SQLException {
        String url = value("MYSQL_URL", DEFAULT_URL);
        String user = value("MYSQL_USER", DEFAULT_USER);
        String password = value("MYSQL_PASSWORD", DEFAULT_PASSWORD);

        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("MySQL JDBC driver was not found.", e);
        }

        return DriverManager.getConnection(url, user, password);
    }

    private static String value(String name, String defaultValue) {
        String value = System.getenv(name);
        return value == null || value.isEmpty() ? defaultValue : value;
    }
}
