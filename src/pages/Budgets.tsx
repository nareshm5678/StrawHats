import { useEffect, useState } from "react";
import { Save, RefreshCw, Play, AlertTriangle, CheckCircle2, Zap, Bell } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Slider } from "@/components/ui/slider";
import { ToggleSwitch } from "@/components/ui/ToggleSwitch";
import { Alert } from "@/components/ui/StatusAlert";
import { Badge } from "@/components/ui/StatusBadge";
import { microSpendCategories } from "@/data/mockData";
import { cn } from "@/lib/utils";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import { doc, getDoc, serverTimestamp, setDoc } from "firebase/firestore";

export default function Budgets() {
  const [showSuccess, setShowSuccess] = useState(false);
  const [isSaving, setIsSaving] = useState(false);
  const [loadedFromDb, setLoadedFromDb] = useState(false);
  
  // Budget limits
  const [monthlyBudget, setMonthlyBudget] = useState(70000);
  const [weeklyFoodLimit, setWeeklyFoodLimit] = useState(5000);
  const [shoppingMonthlyLimit, setShoppingMonthlyLimit] = useState(15000);

  // Warning rules
  const [bigPaymentThreshold, setBigPaymentThreshold] = useState(5000);
  const [duplicateWindowMinutes, setDuplicateWindowMinutes] = useState(60);
  const [coolingTimerSeconds, setCoolingTimerSeconds] = useState(10);

  // Toggles
  const [enableBudgetWarning, setEnableBudgetWarning] = useState(true);
  const [enableFoodRepeatWarning, setEnableFoodRepeatWarning] = useState(true);
  const [enableMicroSpendReminders, setEnableMicroSpendReminders] = useState(true);
  const [enableDuplicateShield, setEnableDuplicateShield] = useState(true);
  const [enableGhostMoney, setEnableGhostMoney] = useState(false);
  const [enableSpendingWrapped, setEnableSpendingWrapped] = useState(true);

  // Micro-spend categories config
  const [microCategories, setMicroCategories] = useState(microSpendCategories);

  // Rule preview
  const [testAmount, setTestAmount] = useState("");
  const [testMerchant, setTestMerchant] = useState("");
  const [testCategory, setTestCategory] = useState("Food");

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setLoadedFromDb(true);
      return;
    }

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setLoadedFromDb(true);
        return;
      }

      try {
        const ref = doc(db, "budgets", user.uid);
        const snap = await getDoc(ref);
        const data: any = snap.exists() ? snap.data() : null;

        if (data) {
          if (typeof data.monthlyBudget === "number") setMonthlyBudget(data.monthlyBudget);
          if (typeof data.weeklyFoodLimit === "number") setWeeklyFoodLimit(data.weeklyFoodLimit);
          if (typeof data.shoppingMonthlyLimit === "number") setShoppingMonthlyLimit(data.shoppingMonthlyLimit);

          if (typeof data.bigPaymentThreshold === "number") setBigPaymentThreshold(data.bigPaymentThreshold);
          if (typeof data.duplicateWindowMinutes === "number") setDuplicateWindowMinutes(data.duplicateWindowMinutes);
          if (typeof data.coolingTimerSeconds === "number") setCoolingTimerSeconds(data.coolingTimerSeconds);

          if (typeof data.enableBudgetWarning === "boolean") setEnableBudgetWarning(data.enableBudgetWarning);
          if (typeof data.enableFoodRepeatWarning === "boolean") setEnableFoodRepeatWarning(data.enableFoodRepeatWarning);
          if (typeof data.enableMicroSpendReminders === "boolean") setEnableMicroSpendReminders(data.enableMicroSpendReminders);
          if (typeof data.enableDuplicateShield === "boolean") setEnableDuplicateShield(data.enableDuplicateShield);
          if (typeof data.enableGhostMoney === "boolean") setEnableGhostMoney(data.enableGhostMoney);
          if (typeof data.enableSpendingWrapped === "boolean") setEnableSpendingWrapped(data.enableSpendingWrapped);

          if (Array.isArray(data.microCategories) && data.microCategories.length > 0) {
            setMicroCategories(data.microCategories);
          }
        } else {
          await setDoc(ref, {
            userId: user.uid,
            monthlyBudget,
            weeklyFoodLimit,
            shoppingMonthlyLimit,
            bigPaymentThreshold,
            duplicateWindowMinutes,
            coolingTimerSeconds,
            enableBudgetWarning,
            enableFoodRepeatWarning,
            enableMicroSpendReminders,
            enableDuplicateShield,
            enableGhostMoney,
            enableSpendingWrapped,
            microCategories,
            updatedAt: serverTimestamp(),
            createdAt: serverTimestamp(),
          });
        }
      } catch (e) {
        console.error("Failed to load budgets config", e);
      } finally {
        setLoadedFromDb(true);
      }
    });

    return () => unsub();
  }, []);

  const handleSave = async () => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setShowSuccess(true);
      setTimeout(() => setShowSuccess(false), 3000);
      return;
    }

    const user = auth.currentUser;
    if (!user?.uid) {
      alert("Please sign in to save settings.");
      return;
    }

    try {
      setIsSaving(true);
      await setDoc(
        doc(db, "budgets", user.uid),
        {
          userId: user.uid,
          monthlyBudget,
          weeklyFoodLimit,
          shoppingMonthlyLimit,
          bigPaymentThreshold,
          duplicateWindowMinutes,
          coolingTimerSeconds,
          enableBudgetWarning,
          enableFoodRepeatWarning,
          enableMicroSpendReminders,
          enableDuplicateShield,
          enableGhostMoney,
          enableSpendingWrapped,
          microCategories,
          updatedAt: serverTimestamp(),
        },
        { merge: true }
      );

      setShowSuccess(true);
      setTimeout(() => setShowSuccess(false), 3000);
    } catch (e) {
      console.error("Failed to save budgets config", e);
      alert("Failed to save settings. Check Firestore permissions.");
    } finally {
      setIsSaving(false);
    }
  };

  const toggleMicroCategory = (id: string) => {
    setMicroCategories(prev => 
      prev.map(cat => cat.id === id ? { ...cat, enabled: !cat.enabled } : cat)
    );
  };

  const updateMicroFrequency = (id: string, value: number) => {
    setMicroCategories(prev =>
      prev.map(cat => cat.id === id ? { ...cat, frequencyThreshold: value } : cat)
    );
  };

  const updateMicroTimeWindow = (id: string, value: string) => {
    setMicroCategories(prev =>
      prev.map(cat => cat.id === id ? { ...cat, timeWindow: value } : cat)
    );
  };

  const getTriggeredWarnings = () => {
    const warnings: string[] = [];
    const amount = Number(testAmount);
    
    if (amount && amount >= bigPaymentThreshold) {
      warnings.push("Big Payment Alert");
    }
    if (testCategory === "Food" && amount && enableFoodRepeatWarning) {
      warnings.push("Food Repeat Warning");
    }
    if (amount && amount < 100 && enableMicroSpendReminders) {
      // Check which micro category
      const category = microCategories.find(
        cat => cat.enabled && amount >= cat.minAmount && amount <= cat.maxAmount
      );
      if (category) {
        warnings.push(`Micro-Spend (${category.range}) Reminder`);
      }
    }
    if (enableBudgetWarning && amount > monthlyBudget * 0.1) {
      warnings.push("Budget Impact Warning");
    }
    
    return warnings;
  };

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Success Alert */}
      {showSuccess && (
        <Alert variant="success" title="Settings Saved" onClose={() => setShowSuccess(false)}>
          Your budget and rule configurations have been updated successfully.
        </Alert>
      )}

      {/* Main Grid */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
        {/* Budget Limits */}
        <div className="card-brutal p-6 space-y-6">
          <div className="flex items-center gap-3">
            <div className="h-12 w-12 rounded-2xl gradient-primary flex items-center justify-center">
              <span className="text-2xl">💰</span>
            </div>
            <div>
              <h2 className="text-lg font-bold text-foreground">Budget Limits</h2>
              <p className="text-sm text-muted-foreground">Set your spending thresholds</p>
            </div>
          </div>

          <div className="space-y-6">
            <div className="space-y-3">
              <div className="flex items-center justify-between">
                <label className="text-sm font-semibold text-foreground">Monthly Budget</label>
                <span className="text-sm font-bold text-primary">₹{monthlyBudget.toLocaleString('en-IN')}</span>
              </div>
              <Slider
                value={[monthlyBudget]}
                onValueChange={(v) => setMonthlyBudget(v[0])}
                min={10000}
                max={200000}
                step={5000}
                className="w-full"
              />
              <Input
                type="number"
                value={monthlyBudget}
                onChange={(e) => setMonthlyBudget(Number(e.target.value))}
                className="h-11 rounded-xl bg-secondary border-2 border-transparent focus:border-primary"
              />
            </div>

            <div className="space-y-3">
              <div className="flex items-center justify-between">
                <label className="text-sm font-semibold text-foreground">Weekly Food Limit</label>
                <span className="text-sm font-bold text-primary">₹{weeklyFoodLimit.toLocaleString('en-IN')}</span>
              </div>
              <Slider
                value={[weeklyFoodLimit]}
                onValueChange={(v) => setWeeklyFoodLimit(v[0])}
                min={1000}
                max={20000}
                step={500}
                className="w-full"
              />
            </div>

            <div className="space-y-3">
              <div className="flex items-center justify-between">
                <label className="text-sm font-semibold text-foreground">Shopping Monthly Limit</label>
                <span className="text-sm font-bold text-primary">₹{shoppingMonthlyLimit.toLocaleString('en-IN')}</span>
              </div>
              <Slider
                value={[shoppingMonthlyLimit]}
                onValueChange={(v) => setShoppingMonthlyLimit(v[0])}
                min={5000}
                max={50000}
                step={1000}
                className="w-full"
              />
            </div>
          </div>
        </div>

        {/* Warning Rules */}
        <div className="card-brutal p-6 space-y-6">
          <div className="flex items-center gap-3">
            <div className="h-12 w-12 rounded-2xl gradient-warning flex items-center justify-center">
              <AlertTriangle className="h-6 w-6 text-foreground" />
            </div>
            <div>
              <h2 className="text-lg font-bold text-foreground">Warning Rules</h2>
              <p className="text-sm text-muted-foreground">Configure alert thresholds</p>
            </div>
          </div>

          <div className="space-y-5">
            <div className="space-y-2">
              <label className="text-sm font-semibold text-foreground">Big Payment Threshold (₹)</label>
              <Input
                type="number"
                value={bigPaymentThreshold}
                onChange={(e) => setBigPaymentThreshold(Number(e.target.value))}
                className="h-11 rounded-xl bg-secondary border-2 border-transparent focus:border-primary"
              />
            </div>

            <div className="space-y-2">
              <label className="text-sm font-semibold text-foreground">Duplicate Window (minutes)</label>
              <Input
                type="number"
                value={duplicateWindowMinutes}
                onChange={(e) => setDuplicateWindowMinutes(Number(e.target.value))}
                className="h-11 rounded-xl bg-secondary border-2 border-transparent focus:border-primary"
              />
              <p className="text-xs text-muted-foreground">Detect duplicate payments within this window</p>
            </div>

            <div className="space-y-2">
              <label className="text-sm font-semibold text-foreground">Cooling Timer (seconds)</label>
              <Input
                type="number"
                value={coolingTimerSeconds}
                onChange={(e) => setCoolingTimerSeconds(Number(e.target.value))}
                min={5}
                max={30}
                className="h-11 rounded-xl bg-secondary border-2 border-transparent focus:border-primary"
              />
              <p className="text-xs text-muted-foreground">Delay before confirming big payments (5-30s)</p>
            </div>
          </div>
        </div>
      </div>

      {/* Micro-Spend Categories Card - NEW FEATURE */}
      <div className="card-brutal p-6 space-y-6">
        <div className="flex items-center gap-3">
          <div className="h-12 w-12 rounded-2xl bg-gradient-to-br from-purple-500 to-pink-500 flex items-center justify-center">
            <Zap className="h-6 w-6 text-white" />
          </div>
          <div className="flex-1">
            <h2 className="text-lg font-bold text-foreground">Micro-Spend Category Configuration</h2>
            <p className="text-sm text-muted-foreground">Set frequency thresholds for each spending range. Popup triggers when frequency exceeded.</p>
          </div>
          <Badge variant="info" className="hidden sm:inline-flex">
            <Bell className="h-3 w-3 mr-1" />
            Smart Alerts
          </Badge>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {microCategories.map((category) => (
            <div 
              key={category.id}
              className={cn(
                "p-4 rounded-xl border-2 transition-all",
                category.enabled 
                  ? "bg-primary/5 border-primary/30" 
                  : "bg-secondary/50 border-transparent"
              )}
            >
              <div className="flex items-center justify-between mb-3">
                <div className="flex items-center gap-2">
                  <span className="text-2xl">
                    {category.minAmount <= 20 ? '🪙' : category.minAmount <= 40 ? '💵' : '💸'}
                  </span>
                  <span className="font-bold text-foreground">{category.range}</span>
                </div>
                <button
                  onClick={() => toggleMicroCategory(category.id)}
                  className={cn(
                    "w-12 h-6 rounded-full transition-colors relative",
                    category.enabled ? "bg-primary" : "bg-muted"
                  )}
                >
                  <span 
                    className={cn(
                      "absolute top-1 w-4 h-4 rounded-full bg-white transition-transform",
                      category.enabled ? "right-1" : "left-1"
                    )}
                  />
                </button>
              </div>

              <div className="space-y-3">
                <div>
                  <label className="text-xs font-medium text-muted-foreground">
                    Trigger after how many transactions?
                  </label>
                  <div className="flex items-center gap-2 mt-1">
                    <Input
                      type="number"
                      min={1}
                      max={20}
                      value={category.frequencyThreshold}
                      onChange={(e) => updateMicroFrequency(category.id, Number(e.target.value))}
                      disabled={!category.enabled}
                      className="h-9 rounded-lg bg-card border text-center font-bold"
                    />
                    <span className="text-sm text-muted-foreground">times</span>
                  </div>
                </div>

                <div>
                  <label className="text-xs font-medium text-muted-foreground">Time window</label>
                  <select
                    value={category.timeWindow}
                    onChange={(e) => updateMicroTimeWindow(category.id, e.target.value)}
                    disabled={!category.enabled}
                    className="w-full h-9 px-2 mt-1 rounded-lg bg-card border text-sm text-foreground"
                  >
                    <option value="hour">Per Hour</option>
                    <option value="day">Per Day</option>
                    <option value="week">Per Week</option>
                  </select>
                </div>
              </div>

              {category.enabled && (
                <div className="mt-3 p-2 rounded-lg bg-warning/10 border border-warning/20">
                  <p className="text-xs text-warning font-medium">
                    ⚡ Popup after {category.frequencyThreshold}+ transactions of {category.range} per {category.timeWindow}
                  </p>
                </div>
              )}
            </div>
          ))}
        </div>
      </div>

      {/* Toggle Switches & Rule Preview */}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
        {/* Toggles */}
        <div className="card-brutal p-6 space-y-4">
          <h3 className="font-bold text-foreground">Alert Toggles</h3>
          <div className="space-y-1">
            <ToggleSwitch
              checked={enableBudgetWarning}
              onChange={setEnableBudgetWarning}
              label="Budget Warning"
              description="Alert when approaching budget limit"
            />
            <ToggleSwitch
              checked={enableFoodRepeatWarning}
              onChange={setEnableFoodRepeatWarning}
              label="Food Repeat Warning"
              description="Alert on consecutive food orders"
            />
            <ToggleSwitch
              checked={enableMicroSpendReminders}
              onChange={setEnableMicroSpendReminders}
              label="Micro-Spend Reminders"
              description="Uses category config above"
            />
            <ToggleSwitch
              checked={enableDuplicateShield}
              onChange={setEnableDuplicateShield}
              label="Duplicate Payment Shield"
              description="Block potential duplicate payments"
            />
            <ToggleSwitch
              checked={enableGhostMoney}
              onChange={setEnableGhostMoney}
              label="Ghost Money Reminder"
              description="Track cash withdrawals and spending"
            />
            <ToggleSwitch
              checked={enableSpendingWrapped}
              onChange={setEnableSpendingWrapped}
              label="Spending Wrapped"
              description="Generate monthly spending reports"
            />
          </div>
        </div>

        {/* Rule Preview & Save */}
        <div className="space-y-6">
          {/* Rule Preview */}
          <div className="card-brutal p-6 space-y-5">
            <div className="flex items-center gap-3">
              <div className="h-10 w-10 rounded-xl bg-secondary flex items-center justify-center">
                <Play className="h-5 w-5 text-primary" />
              </div>
              <div>
                <h2 className="font-bold text-foreground">Rule Preview</h2>
                <p className="text-sm text-muted-foreground">Test your configuration</p>
              </div>
            </div>

            <div className="space-y-4">
              <div className="grid grid-cols-2 gap-4">
                <div className="space-y-2">
                  <label className="text-sm font-medium text-foreground">Test Amount (₹)</label>
                  <Input
                    type="number"
                    placeholder="e.g., 25"
                    value={testAmount}
                    onChange={(e) => setTestAmount(e.target.value)}
                    className="h-11 rounded-xl bg-secondary border-0"
                  />
                </div>
                <div className="space-y-2">
                  <label className="text-sm font-medium text-foreground">Category</label>
                  <select
                    value={testCategory}
                    onChange={(e) => setTestCategory(e.target.value)}
                    className="w-full h-11 px-3 rounded-xl bg-secondary border-0 text-foreground"
                  >
                    <option value="Food">Food</option>
                    <option value="Shopping">Shopping</option>
                    <option value="Travel">Travel</option>
                    <option value="Bills">Bills</option>
                    <option value="Entertainment">Entertainment</option>
                  </select>
                </div>
              </div>
            </div>

            {/* Preview Results */}
            <div className="pt-4 border-t border-border">
              <p className="text-sm font-semibold text-foreground mb-3">Triggered Warnings:</p>
              <div className="space-y-2">
                {testAmount ? (
                  getTriggeredWarnings().length > 0 ? (
                    getTriggeredWarnings().map((warning, i) => (
                      <div key={i} className="flex items-center gap-2 p-3 rounded-xl bg-warning/10 border border-warning/20">
                        <AlertTriangle className="h-4 w-4 text-warning" />
                        <span className="text-sm font-medium text-warning">{warning}</span>
                      </div>
                    ))
                  ) : (
                    <div className="flex items-center gap-2 p-3 rounded-xl bg-success/10 border border-success/20">
                      <CheckCircle2 className="h-4 w-4 text-success" />
                      <span className="text-sm text-success">No warnings triggered</span>
                    </div>
                  )
                ) : (
                  <p className="text-sm text-muted-foreground">Enter values to test</p>
                )}
              </div>
            </div>
          </div>

          {/* Save Section */}
          <div className="card-brutal p-6 space-y-4">
            <Button onClick={handleSave} disabled={!loadedFromDb || isSaving} className="w-full h-12 gradient-primary text-white rounded-xl text-base font-bold">
              <Save className="h-5 w-5 mr-2" />
              {isSaving ? "Saving..." : "Save Settings"}
            </Button>
            <Button variant="outline" className="w-full h-12 rounded-xl border-2">
              <RefreshCw className="h-5 w-5 mr-2" />
              Reset to Defaults
            </Button>
            <p className="text-xs text-muted-foreground text-center">
              Last updated: January 20, 2024 at 3:45 PM
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
