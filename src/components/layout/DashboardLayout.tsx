import { useState } from "react";
import { Outlet, useLocation } from "react-router-dom";
import { Sidebar } from "./Sidebar";
import { Topbar } from "./Topbar";

const pageTitles: Record<string, { title: string; breadcrumb: string }> = {
  "/dashboard": { title: "Overview Dashboard", breadcrumb: "Home / Dashboard" },
  "/transactions": { title: "Transactions", breadcrumb: "Home / Transactions" },
  "/budgets": { title: "Budgets & Rules", breadcrumb: "Home / Configuration" },
  "/reports": { title: "Reports", breadcrumb: "Home / Reports" },
  "/wrapped": { title: "Spending Wrapped", breadcrumb: "Home / Wrapped" },
  "/manual-expenses": { title: "Manual Expenses", breadcrumb: "Home / Manual Expenses" },
  "/nudges": { title: "Nudges Log", breadcrumb: "Home / Notifications" },
  "/challenges": { title: "Challenges", breadcrumb: "Home / Challenges" },
  "/profile": { title: "Profile & Settings", breadcrumb: "Home / Profile" },
};

export function DashboardLayout() {
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const location = useLocation();
  const pageInfo = pageTitles[location.pathname] || { title: "Dashboard", breadcrumb: "Home" };

  return (
    <div className="min-h-screen bg-background">
      <Sidebar isOpen={sidebarOpen} onClose={() => setSidebarOpen(false)} />
      
      <div className="lg:ml-64">
        <Topbar 
          title={pageInfo.title} 
          breadcrumb={pageInfo.breadcrumb}
          onMenuClick={() => setSidebarOpen(true)} 
        />
        
        <main className="p-4 lg:p-6">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
