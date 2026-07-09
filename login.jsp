<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("user") != null) {
        response.sendRedirect("dashboard.jsp"); return;
    }
    String error = (String) request.getAttribute("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1.0"/>
<title>SmartPark — Login</title>
<link rel="stylesheet" href="style.css"/>
</head>
<body>
<div class="login-wrap">
  <div class="login-card">
    <div class="login-brand">
      <div class="brand-icon">🅿</div>
      <div class="brand-name">Smart<span>Park</span></div>
    </div>

    <h1>Welcome back</h1>
    <p class="login-sub">Administrator access portal</p>

    <% if (error != null) { %>
    <div class="error-msg">⚠ <%= error %></div>
    <% } %>

    <form action="LoginServlet" method="post">
      <div class="field-group">
        <label class="field-label">Username</label>
        <input class="field-input" type="text" name="username" placeholder="admin" autocomplete="off" required/>
      </div>
      <div class="field-group">
        <label class="field-label">Password</label>
        <input class="field-input" type="password" name="password" placeholder="••••••••" required/>
      </div>
      <button type="submit" class="btn-modal" style="margin-top:8px;">Access Dashboard →</button>
    </form>
  </div>
</div>
</body>
</html>
