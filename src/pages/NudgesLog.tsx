import { useEffect, useState } from "react";
import { AlertTriangle, CheckCircle2, XCircle, Filter } from "lucide-react";
import { Badge } from "../components/ui/StatusBadge";
import { nudgesLog } from "@/data/mockData";
import { cn } from "@/lib/utils";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import { collection, getDocs, query, where } from "firebase/firestore";

const triggerFilters = ['All', 'budget', 'food', 'micro', 'duplicate'];

type NudgeLogEntry = {
  id: string;
  time: string;
  trigger: string;
  message: string;
  action: string;
};

const normalizeNudgeTrigger = (value?: string) => {
  if (!value) return "budget";
  const trimmed = String(value).trim();
  const lower = trimmed.toLowerCase();
  if (lower === "duplicate" || lower === "duplicate_payment") return "duplicate";
  if (lower === "monthly_budget" || lower === "month_budget" || lower === "budget") return "budget";
  if (lower === "micro" || lower === "micro_spend") return "micro";
  if (lower === "food" || lower === "food_repeat") return "food";
  if (lower === "budget_limit") return "budget";
  return lower;
};

const normalizeNudgeAction = (value?: string) => {
  if (!value) return "Proceed";
  const lower = String(value).trim().toLowerCase();
  if (lower === "cancel" || lower === "cancelled" || lower === "canceled") return "Cancel";
  if (lower === "proceed" || lower === "proceeded") return "Proceed";
  return lower.charAt(0).toUpperCase() + lower.slice(1);
};

export default function NudgesLog() {
  const [selectedTrigger, setSelectedTrigger] = useState("All");
  const demoLogs: NudgeLogEntry[] = nudgesLog.map((log) => ({
    id: log.id,
    time: log.time,
    trigger: normalizeNudgeTrigger((log as any).type || log.trigger),
    message: log.message,
    action: normalizeNudgeAction(log.action),
  }));
  const [logs, setLogs] = useState<NudgeLogEntry[]>(demoLogs);

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setLogs(demoLogs);
      return;
    }

    setLogs([]);

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setLogs([]);
        return;
      }

      try {
        const q = query(collection(db, "nudges"), where("userId", "==", user.uid));
        const snapshot = await getDocs(q);
        const docs: NudgeLogEntry[] = snapshot.docs
          .map((docSnap) => {
            const data: any = docSnap.data();
            const created = data.createdAt?.toDate ? data.createdAt.toDate() : null;
            const time = created instanceof Date && !Number.isNaN(created.getTime())
              ? created.toLocaleString("en-IN", {
                  year: "numeric",
                  month: "2-digit",
                  day: "2-digit",
                  hour: "2-digit",
                  minute: "2-digit",
                  hour12: false,
                })
              : String(data.time || "");

            return {
              id: docSnap.id,
              time,
              trigger: normalizeNudgeTrigger(data.type || data.type_of_nudge || data.typeOfNudge || data.trigger),
              message: String(data.message || ""),
              action: normalizeNudgeAction(data.action),
            };
          })
          .sort((a, b) => (b.time || "").localeCompare(a.time || ""));

        setLogs(docs);
      } catch (e) {
        console.error("Failed to load nudges log", e);
        setLogs([]);
      }
    });

    return () => unsub();
  }, []);

  const filteredLogs = logs.filter((log) => {
    if (selectedTrigger !== 'All' && log.trigger !== selectedTrigger) return false;
    return true;
  });

  const getTriggerLabel = (trigger: string) => {
    const labels: Record<string, { label: string; color: string }> = {
      budget: { label: "Budget", color: "bg-purple-500" },
      food: { label: "Food Repeat", color: "bg-orange-500" },
      micro: { label: "Micro-Spend", color: "bg-blue-500" },
      duplicate: { label: "Duplicate", color: "bg-red-500" },
    };
    return labels[trigger] || { label: trigger, color: "bg-gray-500" };
  };

  const stats = {
    total: logs.length,
    cancelled: logs.filter(n => n.action === 'Cancel').length,
    proceeded: logs.filter(n => n.action === 'Proceed').length,
  };

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Stats */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-card rounded-xl p-5 shadow-card">
          <div className="flex items-center gap-3">
            <div className="h-10 w-10 rounded-xl bg-primary/10 flex items-center justify-center">
              <AlertTriangle className="h-5 w-5 text-primary" />
            </div>
            <div>
              <p className="text-2xl font-bold text-foreground">{stats.total}</p>
              <p className="text-sm text-muted-foreground">Total Nudges</p>
            </div>
          </div>
        </div>
        <div className="bg-card rounded-xl p-5 shadow-card">
          <div className="flex items-center gap-3">
            <div className="h-10 w-10 rounded-xl bg-success/10 flex items-center justify-center">
              <XCircle className="h-5 w-5 text-success" />
            </div>
            <div>
              <p className="text-2xl font-bold text-foreground">{stats.cancelled}</p>
              <p className="text-sm text-muted-foreground">Payments Cancelled</p>
            </div>
          </div>
        </div>
        <div className="bg-card rounded-xl p-5 shadow-card">
          <div className="flex items-center gap-3">
            <div className="h-10 w-10 rounded-xl bg-warning/10 flex items-center justify-center">
              <CheckCircle2 className="h-5 w-5 text-warning" />
            </div>
            <div>
              <p className="text-2xl font-bold text-foreground">{stats.proceeded}</p>
              <p className="text-sm text-muted-foreground">Proceeded Anyway</p>
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-card rounded-xl p-5 shadow-card space-y-4">
        <div className="flex items-center gap-2">
          <Filter className="h-4 w-4 text-muted-foreground" />
          <span className="text-sm font-medium text-foreground">Filters</span>
        </div>
        
        <div className="flex flex-wrap gap-4">
          <div className="space-y-2">
            <label className="text-xs text-muted-foreground">Trigger Type</label>
            <div className="flex flex-wrap gap-2">
              {triggerFilters.map((filter) => (
                <button
                  key={filter}
                  onClick={() => setSelectedTrigger(filter)}
                  className={cn(
                    "px-3 py-1.5 rounded-lg text-sm font-medium transition-all",
                    selectedTrigger === filter
                      ? "gradient-primary text-white"
                      : "bg-secondary text-foreground hover:bg-secondary/80"
                  )}
                >
                  {filter === 'All' ? 'All Types' : getTriggerLabel(filter).label}
                </button>
              ))}
            </div>
          </div>

        </div>
      </div>

      {/* Log Table */}
      <div className="bg-card rounded-xl shadow-card overflow-hidden">
        <div className="px-5 py-4 border-b border-border">
          <h3 className="text-base font-semibold text-foreground">Nudge History</h3>
        </div>
        
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-border bg-secondary/30">
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Time</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Trigger</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Message</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {filteredLogs.map((log) => {
                const trigger = getTriggerLabel(log.trigger);
                return (
                  <tr key={log.id} className="hover:bg-secondary/20 transition-colors">
                    <td className="px-5 py-4 text-sm text-muted-foreground whitespace-nowrap">
                      {log.time}
                    </td>
                    <td className="px-5 py-4">
                      <div className="flex items-center gap-2">
                        <span className={cn("h-2 w-2 rounded-full", trigger.color)} />
                        <span className="text-sm font-medium text-foreground">{trigger.label}</span>
                      </div>
                    </td>
                    <td className="px-5 py-4 text-sm text-foreground max-w-xs truncate">
                      {log.message}
                    </td>
                    <td className="px-5 py-4">
                      <Badge variant={log.action === 'Cancel' ? 'success' : 'secondary'}>
                        {log.action}
                      </Badge>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>

        {filteredLogs.length === 0 && (
          <div className="p-8 text-center text-muted-foreground">
            No nudges match the selected filters.
          </div>
        )}
      </div>
    </div>
  );
}
