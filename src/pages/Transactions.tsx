import { useEffect, useState } from "react";
import { Search, Filter, Download, Calendar, Eye, ChevronLeft, ChevronRight } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Badge } from "@/components/ui/StatusBadge";
import { Modal } from "@/components/ui/Modal";
import { transactions, categories } from "@/data/mockData";
import { cn } from "@/lib/utils";
import { collection, getDocs, query, where } from "firebase/firestore";
import { db, auth } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";

const filterChips = ['All', 'Food', 'Shopping', 'Travel', 'Bills', 'Transfer'];
const statusFilters = ['All Status', 'Success', 'Failed', 'Pending'];

export default function Transactions() {
  const [searchQuery, setSearchQuery] = useState("");
  const [selectedCategory, setSelectedCategory] = useState("All");
  const [selectedStatus, setSelectedStatus] = useState("All Status");
  const [minAmount, setMinAmount] = useState("");
  const [maxAmount, setMaxAmount] = useState("");
  const [selectedTransaction, setSelectedTransaction] = useState<typeof transactions[0] | null>(null);
  const [currentPage, setCurrentPage] = useState(1);
  const [txData, setTxData] = useState(transactions);

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") return;

    setTxData([]);

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setTxData([]);
        return;
      }

      try {
        const q = query(collection(db, "transactions"), where("userId", "==", user.uid));
        const snapshot = await getDocs(q);
        const docs = snapshot.docs.map((docSnap) => {
          const data: any = docSnap.data();
          return {
            id: docSnap.id,
            date: data.date?.toDate ? data.date.toDate().toISOString().slice(0, 10) : data.date || "",
            merchant: data.merchant || data.receiver || "Unknown",
            category: data.category || "Other",
            amount: Number(data.amount) || 0,
            warning: data.warning || null,
            status: data.status || "Success",
          } as typeof transactions[0];
        });

        setTxData(docs);
      } catch (error) {
        console.error("Error loading user transactions from Firestore", error);
        setTxData([]);
      }
    });

    return () => unsub();
  }, []);

  const filteredTransactions = txData.filter((tx) => {
    if (selectedCategory !== 'All' && tx.category !== selectedCategory) return false;
    if (selectedStatus !== 'All Status' && tx.status !== selectedStatus) return false;
    if (searchQuery && !tx.merchant.toLowerCase().includes(searchQuery.toLowerCase())) return false;
    if (minAmount && tx.amount < Number(minAmount)) return false;
    if (maxAmount && tx.amount > Number(maxAmount)) return false;
    return true;
  });

  const getWarningBadge = (warning: string | null) => {
    if (!warning) return null;
    const warningLabels: Record<string, { label: string; variant: 'warning' | 'destructive' | 'info' }> = {
      food_repeat: { label: "Repeat Order", variant: "warning" },
      micro_spend: { label: "Micro Spend", variant: "info" },
      big_payment: { label: "Big Payment", variant: "destructive" },
      duplicate: { label: "Duplicate", variant: "destructive" },
    };
    const w = warningLabels[warning];
    return w ? <Badge variant={w.variant}>{w.label}</Badge> : null;
  };

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Filters Section */}
      <div className="bg-card rounded-xl p-5 shadow-card space-y-4">
        {/* Search and Actions */}
        <div className="flex flex-col md:flex-row gap-4 items-start md:items-center justify-between">
          <div className="relative flex-1 max-w-md">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground" />
            <Input
              placeholder="Search by merchant name..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-10 h-11 rounded-xl bg-secondary border-0"
            />
          </div>
          <Button className="gradient-primary text-white rounded-xl">
            <Download className="h-4 w-4 mr-2" />
            Export CSV
          </Button>
        </div>

        {/* Category Filter Chips */}
        <div className="flex flex-wrap gap-2">
          {filterChips.map((chip) => (
            <button
              key={chip}
              onClick={() => setSelectedCategory(chip)}
              className={cn(
                "px-4 py-2 rounded-xl text-sm font-medium transition-all",
                selectedCategory === chip
                  ? "gradient-primary text-white shadow-md"
                  : "bg-secondary text-foreground hover:bg-secondary/80"
              )}
            >
              {chip}
            </button>
          ))}
        </div>

        {/* Advanced Filters */}
        <div className="flex flex-wrap gap-4 items-end">
          <div className="space-y-1">
            <label className="text-xs text-muted-foreground">Date Range</label>
            <Button variant="outline" className="h-10 rounded-xl gap-2">
              <Calendar className="h-4 w-4" />
              Select dates
            </Button>
          </div>
          <div className="space-y-1">
            <label className="text-xs text-muted-foreground">Min Amount</label>
            <Input
              type="number"
              placeholder="₹0"
              value={minAmount}
              onChange={(e) => setMinAmount(e.target.value)}
              className="w-28 h-10 rounded-xl bg-secondary border-0"
            />
          </div>
          <div className="space-y-1">
            <label className="text-xs text-muted-foreground">Max Amount</label>
            <Input
              type="number"
              placeholder="₹∞"
              value={maxAmount}
              onChange={(e) => setMaxAmount(e.target.value)}
              className="w-28 h-10 rounded-xl bg-secondary border-0"
            />
          </div>
          <div className="space-y-1">
            <label className="text-xs text-muted-foreground">Status</label>
            <select
              value={selectedStatus}
              onChange={(e) => setSelectedStatus(e.target.value)}
              className="h-10 px-3 rounded-xl bg-secondary border-0 text-sm text-foreground"
            >
              {statusFilters.map((status) => (
                <option key={status} value={status}>{status}</option>
              ))}
            </select>
          </div>
        </div>
      </div>

      {/* Transactions Table */}
      <div className="bg-card rounded-xl shadow-card overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-border bg-secondary/30">
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Date</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Merchant</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Category</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Amount</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Warning</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase">Status</th>
                <th className="px-5 py-3 text-left text-xs font-medium text-muted-foreground uppercase"></th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {filteredTransactions.map((tx) => (
                <tr key={tx.id} className="hover:bg-secondary/20 transition-colors">
                  <td className="px-5 py-4 text-sm text-muted-foreground">{tx.date}</td>
                  <td className="px-5 py-4 text-sm font-medium text-foreground">{tx.merchant}</td>
                  <td className="px-5 py-4 text-sm text-muted-foreground">{tx.category}</td>
                  <td className="px-5 py-4 text-sm font-semibold text-foreground">
                    ₹{tx.amount.toLocaleString('en-IN')}
                  </td>
                  <td className="px-5 py-4">{getWarningBadge(tx.warning)}</td>
                  <td className="px-5 py-4">
                    <Badge variant={tx.status === 'Success' ? 'success' : tx.status === 'Failed' ? 'destructive' : 'warning'}>
                      {tx.status}
                    </Badge>
                  </td>
                  <td className="px-5 py-4">
                    <Button 
                      variant="ghost" 
                      size="sm"
                      onClick={() => setSelectedTransaction(tx)}
                      className="text-primary"
                    >
                      <Eye className="h-4 w-4" />
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Pagination */}
        <div className="px-5 py-4 border-t border-border flex items-center justify-between">
          <p className="text-sm text-muted-foreground">
            Showing {filteredTransactions.length} of {txData.length} transactions
          </p>
          <div className="flex items-center gap-2">
            <Button variant="outline" size="sm" disabled={currentPage === 1} onClick={() => setCurrentPage(p => p - 1)}>
              <ChevronLeft className="h-4 w-4" />
            </Button>
            <span className="px-3 py-1 text-sm text-foreground">Page {currentPage}</span>
            <Button variant="outline" size="sm" onClick={() => setCurrentPage(p => p + 1)}>
              <ChevronRight className="h-4 w-4" />
            </Button>
          </div>
        </div>
      </div>

      {/* Transaction Detail Modal */}
      <Modal
        isOpen={!!selectedTransaction}
        onClose={() => setSelectedTransaction(null)}
        title="Transaction Details"
        size="md"
      >
        {selectedTransaction && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <p className="text-sm text-muted-foreground">Merchant</p>
                <p className="text-lg font-semibold text-foreground">{selectedTransaction.merchant}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Amount</p>
                <p className="text-lg font-semibold text-foreground">
                  ₹{selectedTransaction.amount.toLocaleString('en-IN')}
                </p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Category</p>
                <p className="font-medium text-foreground">{selectedTransaction.category}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Date</p>
                <p className="font-medium text-foreground">{selectedTransaction.date}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Status</p>
                <Badge variant={selectedTransaction.status === 'Success' ? 'success' : 'warning'}>
                  {selectedTransaction.status}
                </Badge>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Warning</p>
                {getWarningBadge(selectedTransaction.warning) || (
                  <span className="text-muted-foreground">None</span>
                )}
              </div>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
