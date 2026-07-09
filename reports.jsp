<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%
    if (session.getAttribute("user") == null) {
        response.sendRedirect("login.jsp"); return;
    }

    List<Map<String,String>> records = new ArrayList<>();
    double totalRevenue = 0;
    int totalTx = 0, activeNow = 0;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        Connection con = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/parkingdb?serverTimezone=Asia/Kolkata", "root", "Siddhant");
        ResultSet rs = con.createStatement().executeQuery(
            "SELECT vehicleNo, ownerName, vehicleType, slot, entryTime, exitTime, fee FROM records ORDER BY entryTime DESC");
        while (rs.next()) {
            Map<String,String> row = new HashMap<>();
            row.put("vehicleNo",   rs.getString("vehicleNo"));
            row.put("ownerName",   rs.getString("ownerName"));
            row.put("vehicleType", rs.getString("vehicleType"));
            row.put("slot",        String.valueOf(rs.getInt("slot")));
            row.put("entryTime",   rs.getString("entryTime") != null ? rs.getString("entryTime") : "—");
            row.put("exitTime",    rs.getString("exitTime")  != null ? rs.getString("exitTime")  : "Active");
            row.put("fee",         String.format("%.0f", rs.getDouble("fee")));
            records.add(row);
            totalRevenue += rs.getDouble("fee");
            totalTx++;
            if (rs.getString("exitTime") == null) activeNow++;
        }
        con.close();
    } catch (Exception e) { /* DB not connected */ }
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1.0"/>
<title>SmartPark — Records</title>
<link rel="stylesheet" href="style.css"/>
</head>
<body>
<div class="app">
  <aside class="sidebar">
    <div class="sidebar-brand">
      <div class="brand-icon">🅿</div>
      <div class="brand-name">Smart<span>Park</span></div>
    </div>
    <a class="nav-item" href="dashboard.jsp">⊞ Dashboard</a>
    <a class="nav-item active" href="reports.jsp">📋 Records</a>
    <div class="sidebar-bottom">
      <div class="user-chip">
        <div class="avatar">A</div>
        <div>
          <div class="user-name"><%= session.getAttribute("user") %></div>
          <div class="user-role">Administrator</div>
        </div>
      </div>
      <a href="LogoutServlet" class="logout-btn">↩ Logout</a>
    </div>
  </aside>

  <div class="main">
    <div class="topbar">
      <div>
        <div class="topbar-title">Parking Records</div>
        <div class="topbar-sub">All transactions</div>
      </div>
      <a class="btn btn-enter" href="dashboard.jsp">← Back to Dashboard</a>
    </div>

    <div class="content">
      <!-- Summary -->
      <div class="stats-row" style="grid-template-columns:repeat(3,1fr);">
        <div class="stat-card">
          <div class="stat-label">Total Transactions</div>
          <div class="stat-val cyan"><%= totalTx %></div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Currently Active</div>
          <div class="stat-val green"><%= activeNow %></div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Total Revenue</div>
          <div class="stat-val" style="color:var(--accent3,#f0a84c);">₹<%= String.format("%.0f", totalRevenue) %></div>
        </div>
      </div>

      <!-- Table -->
      <div class="records-wrap">
        <table class="tbl">
          <thead>
            <tr>
              <th>Vehicle No</th>
              <th>Owner</th>
              <th>Type</th>
              <th>Slot</th>
              <th>Entry</th>
              <th>Exit</th>
              <th>Fee (₹)</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            <% if (records.isEmpty()) { %>
            <tr><td colspan="8" style="text-align:center;color:var(--muted);padding:32px;">No records found.</td></tr>
            <% } else {
               for (Map<String,String> r : records) {
                 boolean active = "Active".equals(r.get("exitTime")); %>
            <tr>
              <td style="font-family:monospace;font-weight:600;"><%= r.get("vehicleNo") %></td>
              <td><%= r.get("ownerName") %></td>
              <td><%= r.get("vehicleType") %></td>
              <td>S<%= String.format("%02d", Integer.parseInt(r.get("slot"))) %></td>
              <td style="font-size:12px;color:var(--muted);"><%= r.get("entryTime") %></td>
              <td style="font-size:12px;color:var(--muted);"><%= r.get("exitTime") %></td>
              <td style="font-weight:600;"><%= active ? "—" : "₹" + r.get("fee") %></td>
              <td><span class="badge <%= active ? "active" : "exited" %>"><%= active ? "Active" : "Exited" %></span></td>
            </tr>
            <% } } %>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</div>
</body>
</html>
