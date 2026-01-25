import { useEffect, useState } from "react";
import { Bell, Menu, Search, User, ChevronDown } from "lucide-react";
import { cn } from "@/lib/utils";
import { Button } from "../ui/button";
import { auth } from "@/firebase/firebase";
import { onAuthStateChanged, signOut } from "firebase/auth";

interface TopbarProps {
  title: string;
  breadcrumb?: string;
  onMenuClick: () => void;
}

export function Topbar({ title, breadcrumb, onMenuClick }: TopbarProps) {
  const [showNotifications, setShowNotifications] = useState(false);
  const [showProfile, setShowProfile] = useState(false);
  const [userName, setUserName] = useState("User");
  const [userEmail, setUserEmail] = useState("");

  const notifications = [
    { id: 1, message: "Budget limit reached for Shopping", time: "2m ago" },
    { id: 2, message: "Duplicate payment blocked", time: "1h ago" },
    { id: 3, message: "New spending insights available", time: "3h ago" },
  ];

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setUserName("Demo User");
      setUserEmail("demo@spendguard.local");
      return;
    }

    const unsub = onAuthStateChanged(auth, (user) => {
      if (!user) {
        setUserName("User");
        setUserEmail("");
        return;
      }

      const email = user.email || "";
      const inferredName = email ? email.split("@")[0] : "User";
      const display = (user.displayName || inferredName || "User").trim();

      setUserName(display.charAt(0).toUpperCase() + display.slice(1));
      setUserEmail(email);
    });

    return () => unsub();
  }, []);

  const handleSignOut = async () => {
    try {
      const mode = localStorage.getItem("spendguard_mode");
      if (mode !== "demo") {
        await signOut(auth);
      }
    } catch (error) {
      console.error("Sign out failed", error);
    } finally {
      localStorage.removeItem("spendguard_mode");
      window.location.href = "/";
    }
  };

  return (
    <header className="sticky top-0 z-30 bg-background/80 backdrop-blur-md border-b border-border">
      <div className="flex items-center justify-between px-4 py-3 lg:px-6">
        {/* Left side */}
        <div className="flex items-center gap-4">
          <Button
            variant="ghost"
            size="icon"
            onClick={onMenuClick}
            className="lg:hidden h-9 w-9"
          >
            <Menu className="h-5 w-5" />
          </Button>
          
          <div>
            {breadcrumb && (
              <p className="text-xs text-muted-foreground">{breadcrumb}</p>
            )}
            <h1 className="text-lg font-semibold text-foreground">{title}</h1>
          </div>
        </div>

        {/* Right side */}
        <div className="flex items-center gap-2">
          {/* Search */}
          <div className="hidden md:flex items-center gap-2 px-3 py-2 bg-secondary rounded-xl">
            <Search className="h-4 w-4 text-muted-foreground" />
            <input
              type="text"
              placeholder="Search transactions..."
              className="bg-transparent text-sm outline-none w-48 placeholder:text-muted-foreground"
            />
          </div>

          {/* Notifications */}
          <div className="relative">
            <Button
              variant="ghost"
              size="icon"
              onClick={() => setShowNotifications(!showNotifications)}
              className="h-9 w-9 relative"
            >
              <Bell className="h-5 w-5" />
              <span className="absolute top-1.5 right-1.5 h-2 w-2 bg-destructive rounded-full" />
            </Button>

            {showNotifications && (
              <div className="absolute right-0 mt-2 w-80 bg-card rounded-xl shadow-xl border border-border overflow-hidden animate-slide-up">
                <div className="px-4 py-3 border-b border-border">
                  <h3 className="font-semibold text-foreground">Notifications</h3>
                </div>
                <div className="max-h-64 overflow-y-auto">
                  {notifications.map((n) => (
                    <div key={n.id} className="px-4 py-3 hover:bg-secondary/50 transition-colors cursor-pointer">
                      <p className="text-sm text-foreground">{n.message}</p>
                      <p className="text-xs text-muted-foreground mt-1">{n.time}</p>
                    </div>
                  ))}
                </div>
                <div className="px-4 py-3 border-t border-border">
                  <button className="text-sm text-primary font-medium hover:underline">
                    View all notifications
                  </button>
                </div>
              </div>
            )}
          </div>

          {/* Profile dropdown */}
          <div className="relative">
            <button
              onClick={() => setShowProfile(!showProfile)}
              className="flex items-center gap-2 px-2 py-1.5 rounded-xl hover:bg-secondary transition-colors"
            >
              <div className="h-8 w-8 rounded-full gradient-primary flex items-center justify-center">
                <User className="h-4 w-4 text-white" />
              </div>
              <span className="hidden sm:inline text-sm font-medium text-foreground">{userName}</span>
              <ChevronDown className="h-4 w-4 text-muted-foreground" />
            </button>

            {showProfile && (
              <div className="absolute right-0 mt-2 w-48 bg-card rounded-xl shadow-xl border border-border overflow-hidden animate-slide-up">
                <div className="px-4 py-3 border-b border-border">
                  <p className="font-medium text-foreground">{userName}</p>
                  <p className="text-xs text-muted-foreground">{userEmail || "Not signed in"}</p>
                </div>
                <div className="py-1">
                  <a href="/profile" className="block px-4 py-2 text-sm text-foreground hover:bg-secondary/50 transition-colors">
                    Profile Settings
                  </a>
                  <button
                    type="button"
                    onClick={handleSignOut}
                    className="block w-full text-left px-4 py-2 text-sm text-destructive hover:bg-destructive/10 transition-colors"
                  >
                    Sign out
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </header>
  );
}
