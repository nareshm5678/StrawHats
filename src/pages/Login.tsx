import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { Shield, Eye, EyeOff, ArrowRight, Sparkles, Zap, TrendingUp, Bell } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Checkbox } from "@/components/ui/checkbox";
import { microSpendCategories } from "@/data/mockData";
import { auth, db } from "@/firebase/firebase";
import { createUserWithEmailAndPassword, signInWithEmailAndPassword } from "firebase/auth";
import { doc, setDoc, serverTimestamp } from "firebase/firestore";

export default function Login() {
  const navigate = useNavigate();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [rememberMe, setRememberMe] = useState(false);

  const getErrorCode = (error: unknown): string | null => {
    if (typeof error === "object" && error !== null && "code" in error) {
      return String((error as { code?: unknown }).code || "");
    }
    return null;
  };

  const getFriendlyAuthError = (error: unknown) => {
    const code = getErrorCode(error);

    switch (code) {
      case "auth/configuration-not-found":
        return "Firebase Authentication is not configured for this project/API key. Create/enable Firebase Authentication in Firebase Console, then enable Email/Password provider. Also confirm this API key matches your Firebase Web App config in Project Settings.";
      case "auth/operation-not-allowed":
        return "Email/password authentication is disabled for this Firebase project. You must enable it in Firebase Console > Authentication > Sign-in method > Email/Password.";
      case "auth/unauthorized-domain":
        return "This domain is not authorized for Firebase Auth. Use http://localhost:8080 or add your domain in Firebase Console > Authentication > Settings > Authorized domains.";
      case "auth/invalid-email":
        return "Invalid email address.";
      case "auth/missing-email":
        return "Please enter your email address.";
      case "auth/missing-password":
        return "Please enter your password.";
      case "auth/weak-password":
        return "Password is too weak. Use at least 6 characters.";
      case "auth/email-already-in-use":
        return "This email is already registered. Please sign in instead.";
      case "auth/network-request-failed":
        return "Network error. Please check your internet connection and try again.";
      default:
        return code ? `Authentication error: ${code}` : "Authentication failed.";
    }
  };

  const seedUserCollections = async (uid: string, userEmail: string | null) => {
    console.log("🌱 Starting database seed for user:", uid);
    
    try {
      console.log("📝 Creating user document...");
      await setDoc(
        doc(db, "users", uid),
        {
          email: userEmail,
          plan: "free",
          emailNotifications: true,
          pushNotifications: true,
          weeklyDigest: true,
          createdAt: serverTimestamp(),
        },
        { merge: true }
      );
      console.log("✅ User document created successfully");

      console.log("💳 Creating transaction seed...");
      await setDoc(doc(db, "transactions", `${uid}_seed`), {
        userId: uid,
        amount: "658",
        receiver: "5689231478",
        date: serverTimestamp(),
        category: "Other",
        status: "Success",
      });
      console.log("✅ Transaction seed created");

      console.log("💰 Creating budget document...");
      await setDoc(doc(db, "budgets", uid), {
        userId: uid,
        monthlyBudget: 70000,
        weeklyFoodLimit: 5000,
        shoppingMonthlyLimit: 15000,
        bigPaymentThreshold: 5000,
        duplicateWindowMinutes: 60,
        coolingTimerSeconds: 10,
        enableBudgetWarning: true,
        enableFoodRepeatWarning: true,
        enableMicroSpendReminders: true,
        enableDuplicateShield: true,
        enableGhostMoney: false,
        enableSpendingWrapped: true,
        microCategories: microSpendCategories,
        updatedAt: serverTimestamp(),
        createdAt: serverTimestamp(),
      });
      console.log("✅ Budget document created");

      console.log("🔔 Creating nudge seed...");
      await setDoc(doc(db, "nudges", `${uid}_seed`), {
        userId: uid,
        message: "Welcome to SpendGuard!",
        severity: "Low",
        createdAt: serverTimestamp(),
      });
      console.log("✅ Nudge seed created");

      console.log("📊 Creating manual expense seed...");
      await setDoc(doc(db, "manualExpenses", `${uid}_seed`), {
        userId: uid,
        amount: 0,
        category: "Other",
        note: "Seed record",
        date: serverTimestamp(),
      });
      console.log("✅ Manual expense seed created");

      console.log("🏆 Creating challenge seed...");
      await setDoc(doc(db, "challenges", `${uid}_seed`), {
        userId: uid,
        title: "First Challenge",
        status: "active",
        createdAt: serverTimestamp(),
      });
      console.log("✅ Challenge seed created");

      console.log("📈 Creating weekly report seed...");
      await setDoc(doc(db, "reports_weekly", `${uid}_seed`), {
        userId: uid,
        totalSpend: 0,
        createdAt: serverTimestamp(),
      });
      console.log("✅ Weekly report seed created");

      console.log("📊 Creating monthly report seed...");
      await setDoc(doc(db, "reports_monthly", `${uid}_seed`), {
        userId: uid,
        budgetCompliance: 0,
        createdAt: serverTimestamp(),
      });
      console.log("✅ Monthly report seed created");

      console.log("� Creating wrapped summary seed...");
      await setDoc(doc(db, "wrapped_summary", `${uid}_seed`), {
        userId: uid,
        month: new Date().getMonth() + 1,
        year: new Date().getFullYear(),
        createdAt: serverTimestamp(),
      });
      console.log("✅ Wrapped summary seed created");

      console.log("💳 Creating billing history seed...");
      await setDoc(doc(db, "billingHistory", `${uid}_seed`), {
        userId: uid,
        plan: "Free",
        amount: 0,
        status: "N/A",
        createdAt: serverTimestamp(),
      });
      console.log("✅ Billing history seed created");

      console.log("�🎉 All database seeds created successfully!");
    } catch (error) {
      console.error("❌ Database seeding failed:", error);
      throw error;
    }
  };

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      await signInWithEmailAndPassword(auth, email, password);
      localStorage.setItem("spendguard_mode", "live");
      navigate("/dashboard");
    } catch (error) {
      console.error("Login failed", error);
      alert(getFriendlyAuthError(error));
    }
  };

  const handleSignup = async () => {
    if (!email.trim()) {
      alert("Please enter your email address.");
      return;
    }
    if (password.length < 6) {
      alert("Password must be at least 6 characters.");
      return;
    }

    try {
      const cred = await createUserWithEmailAndPassword(auth, email, password);
      const user = cred.user;

      if (user?.uid) {
        try {
          await seedUserCollections(user.uid, user.email);
        } catch (dbError) {
          console.error("User created but Firestore seed failed", dbError);
          alert("Signup succeeded, but database setup failed. Check Firestore rules/permissions.");
        }
      }

      localStorage.setItem("spendguard_mode", "live");
      navigate("/dashboard");
    } catch (error) {
      console.error("Signup failed", error);
      alert(getFriendlyAuthError(error));
    }
  };

  const handleDemoLogin = () => {
    localStorage.setItem("spendguard_mode", "demo");
    navigate("/dashboard");
  };

  return (
    <div className="min-h-screen flex">
      {/* Left side - Branding */}
      <div className="hidden lg:flex lg:w-1/2 gradient-dark relative overflow-hidden">
        {/* Animated background shapes */}
        <div className="absolute inset-0 overflow-hidden">
          <div className="absolute -top-20 -left-20 w-96 h-96 bg-primary/30 rounded-full blur-3xl animate-pulse" />
          <div className="absolute top-1/2 -right-20 w-80 h-80 bg-orange-400/20 rounded-full blur-3xl" />
          <div className="absolute -bottom-20 left-1/3 w-72 h-72 bg-pink-500/20 rounded-full blur-3xl animate-pulse" style={{ animationDelay: '1s' }} />
        </div>
        
        <div className="relative z-10 flex flex-col justify-center px-12 xl:px-16">
          {/* Logo */}
          <div className="flex items-center gap-4 mb-10">
            <div className="h-16 w-16 rounded-2xl gradient-primary flex items-center justify-center shadow-xl border-2 border-white/20">
              <Shield className="h-9 w-9 text-white" />
            </div>
            <div>
              <h1 className="text-4xl font-bold text-white tracking-tight">SpendGuard</h1>
              <p className="text-white/60 font-medium">UPI Spending Awareness</p>
            </div>
          </div>
          
          <div className="space-y-8 max-w-lg">
            <h2 className="text-5xl font-bold text-white leading-tight">
              Track every <span className="text-gradient-hero">rupee</span> you spend
            </h2>
            <p className="text-xl text-white/70 leading-relaxed">
              Smart nudges, micro-spend tracking, and spending challenges to build better money habits.
            </p>
            
            {/* Feature pills */}
            <div className="flex flex-wrap gap-3">
              <div className="flex items-center gap-2 px-4 py-2 rounded-full bg-white/10 backdrop-blur-sm border border-white/10">
                <Zap className="h-4 w-4 text-primary" />
                <span className="text-sm text-white font-medium">Real-time Alerts</span>
              </div>
              <div className="flex items-center gap-2 px-4 py-2 rounded-full bg-white/10 backdrop-blur-sm border border-white/10">
                <TrendingUp className="h-4 w-4 text-success" />
                <span className="text-sm text-white font-medium">Spending Insights</span>
              </div>
              <div className="flex items-center gap-2 px-4 py-2 rounded-full bg-white/10 backdrop-blur-sm border border-white/10">
                <Bell className="h-4 w-4 text-warning" />
                <span className="text-sm text-white font-medium">Budget Nudges</span>
              </div>
            </div>
            
            {/* Stats */}
            <div className="grid grid-cols-2 gap-4 pt-4">
              {[
                { value: "₹2.5L+", label: "Saved by users" },
                { value: "50K+", label: "Active users" },
                { value: "99.9%", label: "Uptime" },
                { value: "4.8★", label: "User rating" },
              ].map((stat) => (
                <div key={stat.label} className="bg-white/5 rounded-2xl p-5 backdrop-blur-sm border border-white/10">
                  <p className="text-3xl font-bold text-white">{stat.value}</p>
                  <p className="text-sm text-white/50 mt-1">{stat.label}</p>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* Right side - Login form */}
      <div className="w-full lg:w-1/2 flex items-center justify-center p-6 sm:p-8 bg-background">
        <div className="w-full max-w-md space-y-8">
          {/* Mobile logo */}
          <div className="lg:hidden flex items-center justify-center gap-3 mb-8">
            <div className="h-14 w-14 rounded-2xl gradient-primary flex items-center justify-center shadow-lg">
              <Shield className="h-7 w-7 text-white" />
            </div>
            <div>
              <h1 className="text-2xl font-bold text-foreground">SpendGuard</h1>
              <p className="text-xs text-muted-foreground">UPI Spending Awareness</p>
            </div>
          </div>

          <div className="text-center lg:text-left">
            <h2 className="text-3xl font-bold text-foreground">Welcome back! 👋</h2>
            <p className="text-muted-foreground mt-2">Sign in to continue tracking your spending</p>
          </div>

          <form onSubmit={handleLogin} className="space-y-5">
            <div className="space-y-2">
              <label htmlFor="email" className="text-sm font-semibold text-foreground">
                Email address
              </label>
              <Input
                id="email"
                type="email"
                placeholder="john@example.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="h-12 rounded-xl bg-secondary border-2 border-transparent focus:border-primary"
              />
            </div>

            <div className="space-y-2">
              <label htmlFor="password" className="text-sm font-semibold text-foreground">
                Password
              </label>
              <div className="relative">
                <Input
                  id="password"
                  type={showPassword ? "text" : "password"}
                  placeholder="••••••••"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="h-12 rounded-xl bg-secondary border-2 border-transparent focus:border-primary pr-12"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-4 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground transition-colors"
                >
                  {showPassword ? <EyeOff className="h-5 w-5" /> : <Eye className="h-5 w-5" />}
                </button>
              </div>
            </div>

            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Checkbox 
                  id="remember" 
                  checked={rememberMe}
                  onCheckedChange={(checked) => setRememberMe(checked as boolean)}
                />
                <label htmlFor="remember" className="text-sm text-muted-foreground cursor-pointer">
                  Remember me
                </label>
              </div>
              <a href="#" className="text-sm text-primary font-medium hover:underline">
                Forgot password?
              </a>
            </div>

            <Button 
              type="submit" 
              className="w-full h-12 rounded-xl gradient-primary text-white font-bold text-base hover:opacity-90 transition-opacity"
            >
              Sign in
              <ArrowRight className="ml-2 h-5 w-5" />
            </Button>
          </form>

          <div className="relative">
            <div className="absolute inset-0 flex items-center">
              <div className="w-full border-t-2 border-border" />
            </div>
            <div className="relative flex justify-center text-xs uppercase">
              <span className="bg-background px-4 text-muted-foreground font-medium">Or</span>
            </div>
          </div>

          <Button
            type="button"
            variant="outline"
            onClick={handleDemoLogin}
            className="w-full h-12 rounded-xl border-2 border-primary/30 hover:bg-primary/5 text-foreground font-bold"
          >
            <Sparkles className="mr-2 h-5 w-5 text-primary" />
            Continue as Demo User
          </Button>

          <p className="text-center text-sm text-muted-foreground">
            Don't have an account?{" "}
            <button
              type="button"
              onClick={handleSignup}
              className="text-primary font-bold hover:underline"
            >
              Sign up for free
            </button>
          </p>
        </div>
      </div>
    </div>
  );
}
