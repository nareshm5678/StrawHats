import { useEffect, useState } from "react";
import { Plus, Pencil, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Modal } from "@/components/ui/Modal";
import { manualExpenses, categories } from "@/data/mockData";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDocs,
  query,
  serverTimestamp,
  updateDoc,
  where,
} from "firebase/firestore";

interface Expense {
  id: string;
  amount: number;
  category: string;
  note: string;
  date: string;
}

export default function ManualExpenses() {
  const [expenses, setExpenses] = useState<Expense[]>(manualExpenses);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingExpense, setEditingExpense] = useState<Expense | null>(null);
  
  // Form state
  const [amount, setAmount] = useState("");
  const [category, setCategory] = useState("Food");
  const [note, setNote] = useState("");
  const [date, setDate] = useState(new Date().toISOString().split('T')[0]);

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setExpenses(manualExpenses);
      return;
    }

    setExpenses([]);

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setExpenses([]);
        return;
      }

      try {
        const q = query(collection(db, "manualExpenses"), where("userId", "==", user.uid));
        const snapshot = await getDocs(q);
        const docs = snapshot.docs
          .map((docSnap) => {
            const data: any = docSnap.data();
            const dateValue = data.date?.toDate
              ? data.date.toDate().toISOString().slice(0, 10)
              : data.date || "";

            return {
              id: docSnap.id,
              amount: Number(data.amount) || 0,
              category: data.category || "Other",
              note: data.note || "",
              date: dateValue,
            } as Expense;
          })
          .sort((a, b) => (b.date || "").localeCompare(a.date || ""));

        setExpenses(docs);
      } catch (e) {
        console.error("Failed to load manual expenses", e);
        setExpenses([]);
      }
    });

    return () => unsub();
  }, []);

  const openAddModal = () => {
    setEditingExpense(null);
    setAmount("");
    setCategory("Food");
    setNote("");
    setDate(new Date().toISOString().split('T')[0]);
    setIsModalOpen(true);
  };

  const openEditModal = (expense: Expense) => {
    setEditingExpense(expense);
    setAmount(expense.amount.toString());
    setCategory(expense.category);
    setNote(expense.note);
    setDate(expense.date);
    setIsModalOpen(true);
  };

  const handleSave = async () => {
    if (!amount || !category) return;

    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      if (editingExpense) {
        setExpenses(expenses.map(e => 
          e.id === editingExpense.id 
            ? { ...e, amount: Number(amount), category, note, date }
            : e
        ));
      } else {
        const newExpense: Expense = {
          id: Date.now().toString(),
          amount: Number(amount),
          category,
          note,
          date,
        };
        setExpenses([newExpense, ...expenses]);
      }

      setIsModalOpen(false);
      return;
    }

    const user = auth.currentUser;
    if (!user?.uid) {
      alert("Please sign in to save expenses.");
      return;
    }

    try {
      if (editingExpense) {
        await updateDoc(doc(db, "manualExpenses", editingExpense.id), {
          userId: user.uid,
          amount: Number(amount),
          category,
          note,
          date,
          updatedAt: serverTimestamp(),
        });

        setExpenses((prev) =>
          prev.map((e) =>
            e.id === editingExpense.id ? { ...e, amount: Number(amount), category, note, date } : e
          )
        );
      } else {
        const ref = await addDoc(collection(db, "manualExpenses"), {
          userId: user.uid,
          amount: Number(amount),
          category,
          note,
          date,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        });

        const newExpense: Expense = {
          id: ref.id,
          amount: Number(amount),
          category,
          note,
          date,
        };

        setExpenses((prev) => [newExpense, ...prev]);
      }

      setIsModalOpen(false);
    } catch (e) {
      console.error("Failed to save manual expense", e);
      alert("Failed to save expense. Check Firestore permissions.");
    }
  };

  const handleDelete = async (id: string) => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setExpenses(expenses.filter(e => e.id !== id));
      return;
    }

    const user = auth.currentUser;
    if (!user?.uid) {
      alert("Please sign in to delete expenses.");
      return;
    }

    try {
      await deleteDoc(doc(db, "manualExpenses", id));
      setExpenses((prev) => prev.filter((e) => e.id !== id));
    } catch (e) {
      console.error("Failed to delete manual expense", e);
      alert("Failed to delete expense. Check Firestore permissions.");
    }
  };

  const totalExpenses = expenses.reduce((sum, e) => sum + e.amount, 0);

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="text-xl font-semibold text-foreground">Manual Expenses</h2>
          <p className="text-sm text-muted-foreground">Track cash and offline spending</p>
        </div>
        <Button onClick={openAddModal} className="gradient-primary text-white rounded-xl">
          <Plus className="h-4 w-4 mr-2" />
          Add Expense
        </Button>
      </div>

      {/* Summary Card */}
      <div className="bg-card rounded-xl p-5 shadow-card">
        <div className="flex items-center justify-between">
          <div>
            <p className="text-sm text-muted-foreground">Total Manual Expenses</p>
            <p className="text-3xl font-bold text-foreground">₹{totalExpenses.toLocaleString('en-IN')}</p>
          </div>
          <div className="text-right">
            <p className="text-sm text-muted-foreground">This Month</p>
            <p className="text-lg font-semibold text-primary">{expenses.length} entries</p>
          </div>
        </div>
      </div>

      {/* Expenses List */}
      <div className="bg-card rounded-xl shadow-card overflow-hidden">
        <div className="px-5 py-4 border-b border-border">
          <h3 className="text-base font-semibold text-foreground">Recent Entries</h3>
        </div>
        
        {expenses.length === 0 ? (
          <div className="p-8 text-center">
            <p className="text-muted-foreground">No manual expenses added yet.</p>
            <Button onClick={openAddModal} variant="outline" className="mt-4 rounded-xl">
              <Plus className="h-4 w-4 mr-2" />
              Add Your First Expense
            </Button>
          </div>
        ) : (
          <div className="divide-y divide-border">
            {expenses.map((expense) => (
              <div 
                key={expense.id}
                className="px-5 py-4 flex items-center justify-between hover:bg-secondary/20 transition-colors"
              >
                <div className="flex items-center gap-4">
                  <div className="h-10 w-10 rounded-xl bg-primary/10 flex items-center justify-center">
                    <span className="text-lg">
                      {expense.category === 'Food' ? '🍔' : 
                       expense.category === 'Transport' ? '🚗' :
                       expense.category === 'Shopping' ? '🛒' :
                       expense.category === 'Entertainment' ? '🎬' : '💵'}
                    </span>
                  </div>
                  <div>
                    <p className="font-medium text-foreground">₹{expense.amount.toLocaleString('en-IN')}</p>
                    <p className="text-sm text-muted-foreground">{expense.note || expense.category}</p>
                  </div>
                </div>
                
                <div className="flex items-center gap-4">
                  <div className="text-right hidden sm:block">
                    <p className="text-sm text-muted-foreground">{expense.date}</p>
                    <p className="text-xs text-muted-foreground">{expense.category}</p>
                  </div>
                  <div className="flex items-center gap-1">
                    <Button 
                      variant="ghost" 
                      size="icon"
                      onClick={() => openEditModal(expense)}
                      className="h-8 w-8 text-muted-foreground hover:text-primary"
                    >
                      <Pencil className="h-4 w-4" />
                    </Button>
                    <Button 
                      variant="ghost" 
                      size="icon"
                      onClick={() => handleDelete(expense.id)}
                      className="h-8 w-8 text-muted-foreground hover:text-destructive"
                    >
                      <Trash2 className="h-4 w-4" />
                    </Button>
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Add/Edit Modal */}
      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingExpense ? "Edit Expense" : "Add Expense"}
        size="sm"
      >
        <div className="space-y-4">
          <div className="space-y-2">
            <label className="text-sm font-medium text-foreground">Amount (₹)</label>
            <Input
              type="number"
              placeholder="Enter amount"
              value={amount}
              onChange={(e) => setAmount(e.target.value)}
              className="h-11 rounded-xl bg-secondary border-0"
            />
          </div>

          <div className="space-y-2">
            <label className="text-sm font-medium text-foreground">Category</label>
            <select
              value={category}
              onChange={(e) => setCategory(e.target.value)}
              className="w-full h-11 px-3 rounded-xl bg-secondary border-0 text-foreground"
            >
              {categories.map((cat) => (
                <option key={cat} value={cat}>{cat}</option>
              ))}
            </select>
          </div>

          <div className="space-y-2">
            <label className="text-sm font-medium text-foreground">Note</label>
            <Input
              placeholder="What was this for?"
              value={note}
              onChange={(e) => setNote(e.target.value)}
              className="h-11 rounded-xl bg-secondary border-0"
            />
          </div>

          <div className="space-y-2">
            <label className="text-sm font-medium text-foreground">Date</label>
            <Input
              type="date"
              value={date}
              onChange={(e) => setDate(e.target.value)}
              className="h-11 rounded-xl bg-secondary border-0"
            />
          </div>

          <div className="flex gap-3 pt-2">
            <Button 
              variant="outline" 
              onClick={() => setIsModalOpen(false)}
              className="flex-1 h-11 rounded-xl"
            >
              Cancel
            </Button>
            <Button 
              onClick={handleSave}
              className="flex-1 h-11 gradient-primary text-white rounded-xl"
            >
              {editingExpense ? "Save Changes" : "Add Expense"}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
