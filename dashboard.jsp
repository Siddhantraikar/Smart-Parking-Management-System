<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%
    if (session.getAttribute("user") == null) {
        response.sendRedirect("login.jsp"); return;
    }

    final int TOTAL = 20;
    boolean[] slots = new boolean[TOTAL + 1];
    String[] vehicleAtSlot = new String[TOTAL + 1];
    String[] ownerAtSlot   = new String[TOTAL + 1];
    String[] typeAtSlot    = new String[TOTAL + 1];
    String[] entryAtSlot   = new String[TOTAL + 1];
    int occupied = 0;

    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        Connection con = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/parkingdb?serverTimezone=Asia/Kolkata", "root", "Siddhant");
        ResultSet rs = con.createStatement().executeQuery(
            "SELECT vehicleNo, ownerName, vehicleType, slot, entryTime FROM records WHERE exitTime IS NULL");
        while (rs.next()) {
            int s = rs.getInt("slot");
            if (s >= 1 && s <= TOTAL) {
                slots[s] = true;
                vehicleAtSlot[s] = rs.getString("vehicleNo");
                ownerAtSlot[s]   = rs.getString("ownerName");
                typeAtSlot[s]    = rs.getString("vehicleType");
                entryAtSlot[s]   = rs.getString("entryTime");
                occupied++;
            }
        }
        con.close();
    } catch (Exception e) { /* DB not connected */ }

    int available = TOTAL - occupied;
    int freeSlot  = -1;
    for (int i = 1; i <= TOTAL; i++) { if (!slots[i]) { freeSlot = i; break; } }

    String msg = (String) request.getAttribute("msg");
    String err = (String) request.getAttribute("err");
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1.0"/>
<title>SmartPark — Dashboard</title>
<link rel="stylesheet" href="style.css"/>
</head>
<body>

<!-- Toast -->
<div class="toast <%= msg != null ? "success show" : (err != null ? "error show" : "") %>" id="toast">
  <% if (msg != null) { %> ✓ <%= msg %> <% } else if (err != null) { %> ✕ <%= err %> <% } %>
</div>

<!-- Entry Modal -->
<div class="overlay" id="entryOverlay">
  <div class="modal">
    <div class="modal-head">
      <div class="modal-title">🚗 Vehicle Entry</div>
      <button class="modal-close" onclick="closeModal('entryOverlay')">✕</button>
    </div>
    <div class="slot-assigned">
      <div class="slot-badge">🅿</div>
      <div>
        <div class="slot-info-text">Auto-assigned slot</div>
        <div class="slot-info-num"><%= freeSlot == -1 ? "FULL" : "Slot #" + freeSlot %></div>
      </div>
    </div>
    <form action="EnterVehicleServlet" method="post">
      <div class="field-group">
        <label class="field-label">Vehicle Number</label>
        <input class="field-input" type="text" name="vehicleNo" placeholder="MH12AB1234" required/>
      </div>
      <div class="field-group">
        <label class="field-label">Owner Name</label>
        <input class="field-input" type="text" name="ownerName" placeholder="Rahul Sharma" required/>
      </div>
      <div class="field-group">
        <label class="field-label">Vehicle Type</label>
        <select class="field-input" name="vehicleType">
          <option>Car</option><option>Bike</option><option>Auto</option><option>Truck</option>
        </select>
      </div>
      <div class="field-group">
        <label class="field-label">Rates</label>
        <div style="font-size:13px;color:var(--accent);">Bike ₹10 · Auto ₹15 · Car ₹20 · Truck ₹40 (per hr)</div>
      </div>
      <% if (freeSlot == -1) { %>
        <div style="color:var(--danger);font-size:13px;margin-bottom:14px;">⚠ Parking is full!</div>
      <% } else { %>
        <button type="submit" class="btn-modal">Assign Slot & Park →</button>
      <% } %>
    </form>
  </div>
</div>

<!-- Exit Modal -->
<div class="overlay" id="exitOverlay">
  <div class="modal">
    <div class="modal-head">
      <div class="modal-title">🔍 Vehicle Exit</div>
      <button class="modal-close" onclick="closeModal('exitOverlay')">✕</button>
    </div>
    <form action="ExitVehicleServlet" method="post">
      <div class="field-group">
        <label class="field-label">Vehicle Number</label>
        <input class="field-input" type="text" name="vehicleNo" placeholder="MH12AB1234" required
               oninput="previewExit(this.value)"/>
      </div>
      <div id="exitPreview" style="display:none;" class="pay-table">
        <div class="pay-row"><span class="pay-key">Slot</span><span class="pay-val" id="pre-slot">—</span></div>
        <div class="pay-row"><span class="pay-key">Owner</span><span class="pay-val" id="pre-owner">—</span></div>
        <div class="pay-row"><span class="pay-key">Entry</span><span class="pay-val" id="pre-entry">—</span></div>
        <div class="pay-row"><span class="pay-key">Duration</span><span class="pay-val" id="pre-dur">—</span></div>
        <div class="pay-row"><span class="pay-key">Estimated Fee</span><span class="pay-val big" id="pre-fee">₹0</span></div>
      </div>
      <button type="submit" class="btn-modal exit">Process Exit & Payment →</button>
    </form>
  </div>
</div>

<!-- Payment Modal -->
<div class="overlay" id="paymentOverlay">
  <div class="modal">
    <div class="modal-head">
      <div class="modal-title">💳 Payment Due</div>
      <button class="modal-close" onclick="closeModal('paymentOverlay')">✕</button>
    </div>
    <div class="pay-table">
      <div class="pay-row"><span class="pay-key">Vehicle</span><span class="pay-val" id="pay-vehicle">—</span></div>
      <div class="pay-row"><span class="pay-key">Owner</span><span class="pay-val" id="pay-owner">—</span></div>
      <div class="pay-row"><span class="pay-key">Slot</span><span class="pay-val" id="pay-slot">—</span></div>
      <div class="pay-row"><span class="pay-key">Entry</span><span class="pay-val" id="pay-entry">—</span></div>
      <div class="pay-row"><span class="pay-key">Duration</span><span class="pay-val" id="pay-dur">—</span></div>
      <div class="pay-row"><span class="pay-key">Rate</span><span class="pay-val" id="pay-rate">—</span></div>
      <div class="pay-row"><span class="pay-key" style="font-weight:700;">TOTAL</span><span class="pay-val big" id="pay-total">₹0</span></div>
    </div>
    <div class="qr-zone">
      <div class="qr-label" style="margin-bottom:8px;">Scan to Pay via UPI</div>
      <div class="qr-box">
        <img src="images/qr.png" alt="QR"> 
        
      </div>
      <div class="qr-label">UPI ID: siddhantraikar5-1@okhdfcbank</div>
      <div class="qr-amount" id="qr-amount">₹0</div>
    </div>
    <form action="ExitVehicleServlet" method="post">
      <input type="hidden" name="vehicleNo" id="payVehicleInput"/>
      <input type="hidden" name="confirmed" value="true"/>
      <button type="submit" class="btn-modal exit">✓ Confirm Payment & Release Slot</button>
    </form>
  </div>
</div>

<!-- App Layout -->
<div class="app">
  <aside class="sidebar">
    <div class="sidebar-brand">
      <div class="brand-icon">🅿</div>
      <div class="brand-name">Smart<span>Park</span></div>
    </div>
    <a class="nav-item active" href="dashboard.jsp">⊞ Dashboard</a>
    <a class="nav-item" href="reports.jsp">📋 Records</a>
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
        <div class="topbar-title">Parking Dashboard</div>
        <div class="topbar-sub">Real-time lot monitor</div>
      </div>
      <div class="clock" id="clock">--:--:--</div>
    </div>

    <div class="content">
      <!-- Stats -->
      <div class="stats-row">
        <div class="stat-card">
          <div class="stat-label">Available</div>
          <div class="stat-val green"><%= available %></div>
          <div class="stat-sub">of <%= TOTAL %> total slots</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Occupied</div>
          <div class="stat-val red"><%= occupied %></div>
          <div class="stat-sub"><%= TOTAL > 0 ? (occupied * 100 / TOTAL) : 0 %>% capacity</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Total Slots</div>
          <div class="stat-val cyan"><%= TOTAL %></div>
          <div class="stat-sub">Ground floor lot</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Base Rate</div>
          <div class="stat-val" style="color:var(--accent3,#f0a84c);">₹20</div>
          <div class="stat-sub">per hour · Car</div>
        </div>
      </div>

      <!-- Actions -->
      <div class="action-row">
        <button class="btn btn-enter" onclick="openModal('entryOverlay')">＋ Vehicle Entry</button>
        <button class="btn btn-exit"  onclick="openModal('exitOverlay')">→ Vehicle Exit</button>
        <a class="btn btn-records" href="reports.jsp">📋 View Records</a>
      </div>

      <!-- Parking Grid -->
      <div class="lot-wrap">
        <div class="lot-header">
          <div class="lot-title">Parking Layout — Ground Floor</div>
          <div class="legend">
            <div class="leg"><div class="leg-dot free"></div> Free</div>
            <div class="leg"><div class="leg-dot occ"></div> Occupied</div>
          </div>
        </div>
        <div style="font-size:10px;color:var(--muted);letter-spacing:1px;text-align:center;margin-bottom:12px;text-transform:uppercase;">▼ Entrance / Exit ▼</div>
        <div class="lot-road">
          <!-- Left column: slots 1–5 and 11–15 -->
          <div class="lot-col">
            <%
              int[][] leftSlots = {{1,2,3,4,5},{11,12,13,14,15}};
              for (int[] group : leftSlots) {
                for (int s : group) {
                  boolean occ = slots[s];
                  String cls  = occ ? "occ" : "free";
                  String icon = occ ? ("Bike".equals(typeAtSlot[s]) ? "🏍" : "🚗") : "○";
                  String veh  = occ && vehicleAtSlot[s] != null ? vehicleAtSlot[s] : "Available";
            %>
            <div class="slot <%= cls %>" onclick="slotClick(<%= s %>, '<%= cls %>')"
                 <% if (occ) { %>
                 data-veh="<%= vehicleAtSlot[s] %>" data-owner="<%= ownerAtSlot[s] %>"
                 data-type="<%= typeAtSlot[s] %>" data-entry="<%= entryAtSlot[s] %>"
                 <% } %>>
              <div class="slot-num">S<%= String.format("%02d", s) %></div>
              <div class="slot-icon"><%= icon %></div>
              <div class="slot-vehicle"><%= veh %></div>
            </div>
            <% } } %>
          </div>

          <div class="road-strip">
            <div class="road-label">Drive Lane</div>
            <div class="road-arrow">⬆</div>
            <div class="road-arrow">⬇</div>
          </div>

          <!-- Right column: slots 6–10 and 16–20 -->
          <div class="lot-col">
            <%
              int[][] rightSlots = {{6,7,8,9,10},{16,17,18,19,20}};
              for (int[] group : rightSlots) {
                for (int s : group) {
                  boolean occ = slots[s];
                  String cls  = occ ? "occ" : "free";
                  String icon = occ ? ("Bike".equals(typeAtSlot[s]) ? "🏍" : "🚗") : "○";
                  String veh  = occ && vehicleAtSlot[s] != null ? vehicleAtSlot[s] : "Available";
            %>
            <div class="slot <%= cls %>" onclick="slotClick(<%= s %>, '<%= cls %>')"
                 <% if (occ) { %>
                 data-veh="<%= vehicleAtSlot[s] %>" data-owner="<%= ownerAtSlot[s] %>"
                 data-type="<%= typeAtSlot[s] %>" data-entry="<%= entryAtSlot[s] %>"
                 <% } %>>
              <div class="slot-num">S<%= String.format("%02d", s) %></div>
              <div class="slot-icon"><%= icon %></div>
              <div class="slot-vehicle"><%= veh %></div>
            </div>
            <% } } %>
          </div>
        </div>
      </div>
    </div><!-- /content -->
  </div><!-- /main -->
</div><!-- /app -->

<script>
// Clock
setInterval(() => {
  document.getElementById('clock').textContent =
    new Date().toLocaleTimeString('en-IN', {hour:'2-digit', minute:'2-digit', second:'2-digit'});
}, 1000);

// Toast auto-hide
setTimeout(() => document.getElementById('toast')?.classList.remove('show'), 4000);

// Modals
function openModal(id)  { document.getElementById(id).classList.add('open'); }
function closeModal(id) { document.getElementById(id).classList.remove('open'); }
document.querySelectorAll('.overlay').forEach(o =>
  o.addEventListener('click', e => { if (e.target === o) o.classList.remove('open'); })
);

// Slot data embedded from server
const slotData = {
<% for (int s = 1; s <= TOTAL; s++) {
   if (slots[s]) { %>
  <%= s %>: { veh:"<%= vehicleAtSlot[s] %>", owner:"<%= ownerAtSlot[s] %>",
              type:"<%= typeAtSlot[s] %>", entry:"<%= entryAtSlot[s] %>" },
<% } } %>
};

function calcDuration(entryStr) {
  try {
    const diff = Date.now() - new Date(entryStr.replace('T', ' '));
    const hrs  = Math.floor(diff / 3600000);
    const mins = Math.floor((diff % 3600000) / 60000);
    return { hrs, mins, display: hrs + 'h ' + mins + 'm' };
  } catch { return { hrs:0, mins:0, display:'—' }; }
}

function calcFee(type, hrs, mins) {
  const rate    = type === 'Bike' ? 10 : type === 'Truck' ? 40 : type === 'Auto' ? 15 : 20;
  const billHrs = Math.max(1, hrs + (mins > 0 ? 1 : 0));
  return { fee: billHrs * rate, rate };
}

function slotClick(num, cls) {
  if (cls === 'free') { openModal('entryOverlay'); return; }
  const d = slotData[num];
  if (!d) return;
  const dur = calcDuration(d.entry);
  const { fee, rate } = calcFee(d.type, dur.hrs, dur.mins);

  document.getElementById('pay-vehicle').textContent = d.veh;
  document.getElementById('pay-owner').textContent   = d.owner;
  document.getElementById('pay-slot').textContent    = 'S' + String(num).padStart(2,'0');
  document.getElementById('pay-entry').textContent   = d.entry.replace('T',' ');
  document.getElementById('pay-dur').textContent     = dur.display;
  document.getElementById('pay-rate').textContent    = '₹' + rate + '/hr';
  document.getElementById('pay-total').textContent   = '₹' + fee;
  document.getElementById('qr-amount').textContent   = '₹' + fee;
  document.getElementById('payVehicleInput').value   = d.veh;
  openModal('paymentOverlay');
}

function previewExit(val) {
  const match = Object.keys(slotData).find(k => slotData[k].veh.toUpperCase() === val.toUpperCase());
  const el    = document.getElementById('exitPreview');
  if (match) {
    const d = slotData[match];
    const dur = calcDuration(d.entry);
    const { fee } = calcFee(d.type, dur.hrs, dur.mins);
    document.getElementById('pre-slot').textContent  = 'S' + String(match).padStart(2,'0');
    document.getElementById('pre-owner').textContent = d.owner;
    document.getElementById('pre-entry').textContent = d.entry.replace('T',' ');
    document.getElementById('pre-dur').textContent   = dur.display;
    document.getElementById('pre-fee').textContent   = '₹' + fee;
    el.style.display = 'block';
  } else {
    el.style.display = 'none';
  }
}
</script>
</body>
</html>
