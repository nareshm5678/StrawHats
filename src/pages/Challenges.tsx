import { useEffect, useState } from "react";
import { 
  Trophy, 
  Target, 
  Gift, 
  Flame, 
  Medal, 
  Star, 
  Plus,
  Calendar,
  CheckCircle2,
  Clock,
  Sparkles,
  X
} from "lucide-react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Badge } from "@/components/ui/StatusBadge";
import { Modal } from "@/components/ui/Modal";
import { cn } from "@/lib/utils";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import {
  addDoc,
  collection,
  getDocs,
  query,
  serverTimestamp,
  where,
} from "firebase/firestore";

// Demo challenges data
const activeChallenges = [
  { 
    id: '1', 
    title: 'No Zomato for 3 Days', 
    description: 'Skip food delivery and cook at home',
    target: 3, 
    progress: 2, 
    unit: 'days',
    reward: 'scratch_card',
    category: 'Food',
    emoji: '🍳',
    endsIn: '1 day left'
  },
  { 
    id: '2', 
    title: 'Micro-Spend Free Week', 
    description: 'No transactions under ₹50',
    target: 7, 
    progress: 4, 
    unit: 'days',
    reward: 'badge',
    category: 'Savings',
    emoji: '💪',
    endsIn: '3 days left'
  },
  { 
    id: '3', 
    title: 'Weekend Wallet Lock', 
    description: 'Spend less than ₹500 this weekend',
    target: 500, 
    progress: 320, 
    unit: '₹',
    reward: 'scratch_card',
    category: 'Budget',
    emoji: '🔒',
    endsIn: '2 days left'
  },
];

const completedChallenges = [
  { id: '4', title: 'Coffee Shop Detox', completed: '3 days ago', badge: 'Caffeine Free ☕' },
  { id: '5', title: '₹1000 Saved in a Week', completed: '1 week ago', badge: 'Super Saver 💰' },
  { id: '6', title: 'No Amazon for 5 Days', completed: '2 weeks ago', badge: 'Cart Crusher 🛒' },
];

const earnedBadges = [
  { id: '1', title: 'Streak Master', emoji: '🔥', description: '7-day challenge streak', rarity: 'epic' },
  { id: '2', title: 'Budget Boss', emoji: '👑', description: 'Completed 5 budget challenges', rarity: 'legendary' },
  { id: '3', title: 'Food Fighter', emoji: '🥗', description: 'Beat 3 food challenges', rarity: 'rare' },
  { id: '4', title: 'Early Bird', emoji: '🌅', description: 'First challenge completed', rarity: 'common' },
  { id: '5', title: 'Penny Pincher', emoji: '🪙', description: 'Saved ₹5000 via challenges', rarity: 'epic' },
  { id: '6', title: 'Weekend Warrior', emoji: '⚔️', description: 'Beat weekend challenge', rarity: 'rare' },
];

const suggestedChallenges = [
  { title: 'Skip Swiggy for 4 days', category: 'Food', difficulty: 'Medium', reward: '🎫 Scratch Card' },
  { title: 'No shopping apps for a week', category: 'Shopping', difficulty: 'Hard', reward: '🏆 Gold Badge' },
  { title: 'Commute without Uber for 3 days', category: 'Travel', difficulty: 'Easy', reward: '🎫 Scratch Card' },
  { title: 'Stay under ₹200/day for 5 days', category: 'Budget', difficulty: 'Hard', reward: '🏆 Gold Badge' },
];

export default function Challenges() {
  const [showNewChallenge, setShowNewChallenge] = useState(false);
  const [showScratchCard, setShowScratchCard] = useState(false);
  const [scratchRevealed, setScratchRevealed] = useState(false);
  const [newChallenge, setNewChallenge] = useState({ title: '', target: '', days: '3' });

  const [active, setActive] = useState(activeChallenges);
  const [completed, setCompleted] = useState(completedChallenges);
  const [totalSaved, setTotalSaved] = useState<number>(2450);
  const [streakDays, setStreakDays] = useState<number>(12);

  const getRarityColor = (rarity: string) => {
    switch (rarity) {
      case 'legendary': return 'from-yellow-400 to-orange-500';
      case 'epic': return 'from-purple-400 to-pink-500';
      case 'rare': return 'from-blue-400 to-cyan-500';
      default: return 'from-gray-400 to-gray-500';
    }
  };

  const handleScratch = () => {
    setScratchRevealed(true);
  };

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setActive(activeChallenges);
      setCompleted(completedChallenges);
      setTotalSaved(2450);
      setStreakDays(12);
      return;
    }

    setActive([]);
    setCompleted([]);
    setTotalSaved(0);
    setStreakDays(0);

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setActive([]);
        setCompleted([]);
        setTotalSaved(0);
        setStreakDays(0);
        return;
      }

      try {
        const q = query(collection(db, "challenges"), where("userId", "==", user.uid));
        const snapshot = await getDocs(q);

        const now = new Date();

        const nextActive: typeof activeChallenges = [];
        const nextCompleted: typeof completedChallenges = [];
        let saved = 0;
        let streak = 0;

        for (const docSnap of snapshot.docs) {
          const data: any = docSnap.data();
          const status = String(data.status || "active");

          const endsAt: Date | null = data.endsAt?.toDate ? data.endsAt.toDate() : (data.endsAt instanceof Date ? data.endsAt : null);
          let endsIn = "";
          if (endsAt instanceof Date && !Number.isNaN(endsAt.getTime())) {
            const diffDays = Math.ceil((endsAt.getTime() - now.getTime()) / (1000 * 60 * 60 * 24));
            endsIn = diffDays <= 0 ? "Ended" : diffDays === 1 ? "1 day left" : `${diffDays} days left`;
          }

          if (status === "completed") {
            const completedAt: Date | null = data.completedAt?.toDate ? data.completedAt.toDate() : null;
            nextCompleted.push({
              id: docSnap.id,
              title: data.title || "Completed Challenge",
              completed: completedAt instanceof Date && !Number.isNaN(completedAt.getTime())
                ? completedAt.toLocaleDateString("en-IN")
                : "Completed",
              badge: data.badge || "Completed",
            });

            saved += Number(data.savedAmount) || 0;
          } else {
            const target = Number(data.target);
            const progress = Number(data.progress);
            nextActive.push({
              id: docSnap.id,
              title: data.title || "New Challenge",
              description: data.description || "",
              target: Number.isFinite(target) && target > 0 ? target : 1,
              progress: Number.isFinite(progress) && progress >= 0 ? progress : 0,
              unit: data.unit || "days",
              reward: data.reward || "badge",
              category: data.category || "Budget",
              emoji: data.emoji || "🎯",
              endsIn: endsIn || data.endsIn || "",
            });

            streak = Math.max(streak, Number(data.streakDays) || 0);
          }
        }

        setActive(nextActive);
        setCompleted(nextCompleted);
        setTotalSaved(saved);
        setStreakDays(streak);
      } catch (e) {
        console.error("Failed to load challenges", e);
        setActive([]);
        setCompleted([]);
        setTotalSaved(0);
        setStreakDays(0);
      }
    });

    return () => unsub();
  }, []);

  const handleCreateChallenge = async () => {
    const title = newChallenge.title.trim();
    if (!title) return;

    const mode = localStorage.getItem("spendguard_mode");
    const targetDays = Number(newChallenge.days) || 3;
    const targetValue = Number(newChallenge.target);
    const hasExplicitTarget = Number.isFinite(targetValue) && targetValue > 0;
    const target = hasExplicitTarget ? targetValue : targetDays;
    const unit = hasExplicitTarget ? "₹" : "days";

    if (mode === "demo") {
      const created = {
        id: Date.now().toString(),
        title,
        description: "",
        target,
        progress: 0,
        unit,
        reward: "badge",
        category: "Budget",
        emoji: "🎯",
        endsIn: `${targetDays} days left`,
      };

      setActive((prev) => [created, ...prev]);
      setShowNewChallenge(false);
      setNewChallenge({ title: '', target: '', days: '3' });
      return;
    }

    const user = auth.currentUser;
    if (!user?.uid) {
      alert("Please sign in to create a challenge.");
      return;
    }

    try {
      const endsAt = new Date();
      endsAt.setDate(endsAt.getDate() + targetDays);

      const ref = await addDoc(collection(db, "challenges"), {
        userId: user.uid,
        title,
        description: "",
        target,
        progress: 0,
        unit,
        reward: "badge",
        category: "Budget",
        emoji: "🎯",
        endsAt,
        status: "active",
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });

      setActive((prev) => [
        {
          id: ref.id,
          title,
          description: "",
          target,
          progress: 0,
          unit,
          reward: "badge",
          category: "Budget",
          emoji: "🎯",
          endsIn: `${targetDays} days left`,
        },
        ...prev,
      ]);

      setShowNewChallenge(false);
      setNewChallenge({ title: '', target: '', days: '3' });
    } catch (e) {
      console.error("Failed to create challenge", e);
      alert("Failed to create challenge. Check Firestore permissions.");
    }
  };

  return (
    <div className="space-y-8 animate-fade-in">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-foreground flex items-center gap-2">
            <span className="text-3xl">🎯</span> Spending Challenges
          </h1>
          <p className="text-muted-foreground mt-1">Set goals, earn badges, win rewards!</p>
        </div>
        <Button 
          onClick={() => setShowNewChallenge(true)}
          className="gradient-primary text-white rounded-xl font-semibold"
        >
          <Plus className="h-5 w-5 mr-2" />
          New Challenge
        </Button>
      </div>

      {/* Stats Bar */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <div className="card-brutal p-4 flex items-center gap-3">
          <div className="h-12 w-12 rounded-xl bg-primary/10 flex items-center justify-center">
            <Flame className="h-6 w-6 text-primary" />
          </div>
          <div>
            <p className="text-2xl font-bold text-foreground">{streakDays}</p>
            <p className="text-xs text-muted-foreground">Day Streak</p>
          </div>
        </div>
        <div className="card-brutal p-4 flex items-center gap-3">
          <div className="h-12 w-12 rounded-xl bg-success/10 flex items-center justify-center">
            <Trophy className="h-6 w-6 text-success" />
          </div>
          <div>
            <p className="text-2xl font-bold text-foreground">{completed.length}</p>
            <p className="text-xs text-muted-foreground">Completed</p>
          </div>
        </div>
        <div className="card-brutal p-4 flex items-center gap-3">
          <div className="h-12 w-12 rounded-xl bg-warning/10 flex items-center justify-center">
            <Medal className="h-6 w-6 text-warning" />
          </div>
          <div>
            <p className="text-2xl font-bold text-foreground">6</p>
            <p className="text-xs text-muted-foreground">Badges Earned</p>
          </div>
        </div>
        <div className="card-brutal p-4 flex items-center gap-3">
          <div className="h-12 w-12 rounded-xl bg-info/10 flex items-center justify-center">
            <Gift className="h-6 w-6 text-info" />
          </div>
          <div>
            <p className="text-2xl font-bold text-foreground">₹{totalSaved.toLocaleString('en-IN')}</p>
            <p className="text-xs text-muted-foreground">Total Saved</p>
          </div>
        </div>
      </div>

      {/* Active Challenges */}
      <div className="space-y-4">
        <h2 className="text-lg font-bold text-foreground flex items-center gap-2">
          <Target className="h-5 w-5 text-primary" />
          Active Challenges
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {active.map((challenge) => (
            <div 
              key={challenge.id}
              className="card-brutal p-5 space-y-4 hover:border-primary/30 transition-all"
            >
              <div className="flex items-start justify-between">
                <div className="flex items-center gap-3">
                  <span className="text-3xl">{challenge.emoji}</span>
                  <div>
                    <h3 className="font-bold text-foreground">{challenge.title}</h3>
                    <p className="text-xs text-muted-foreground">{challenge.description}</p>
                  </div>
                </div>
              </div>
              
              <div className="space-y-2">
                <div className="flex items-center justify-between text-sm">
                  <span className="text-muted-foreground">Progress</span>
                  <span className="font-bold text-foreground">
                    {challenge.progress}/{challenge.target} {challenge.unit}
                  </span>
                </div>
                <div className="h-3 bg-secondary rounded-full overflow-hidden">
                  <div 
                    className="h-full gradient-primary rounded-full transition-all duration-500"
                    style={{ width: `${Math.min(100, (challenge.progress / challenge.target) * 100)}%` }}
                  />
                </div>
              </div>

              <div className="flex items-center justify-between pt-2 border-t border-border">
                <div className="flex items-center gap-1 text-xs text-muted-foreground">
                  <Clock className="h-3 w-3" />
                  {challenge.endsIn}
                </div>
                <Badge variant={challenge.reward === 'scratch_card' ? 'warning' : 'success'}>
                  {challenge.reward === 'scratch_card' ? '🎫 Scratch Card' : '🏆 Badge'}
                </Badge>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Earned Badges */}
      <div className="space-y-4">
        <h2 className="text-lg font-bold text-foreground flex items-center gap-2">
          <Star className="h-5 w-5 text-warning" />
          Your Badge Collection
        </h2>
        <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-6 gap-4">
          {earnedBadges.map((badge) => (
            <div 
              key={badge.id}
              className={cn(
                "relative p-4 rounded-2xl text-center cursor-pointer group",
                "bg-gradient-to-br border-2 border-transparent",
                getRarityColor(badge.rarity)
              )}
            >
              <div className="bg-card rounded-xl p-3 -mt-1 -mx-1 mb-2">
                <span className="text-4xl block">{badge.emoji}</span>
              </div>
              <h4 className="text-xs font-bold text-white">{badge.title}</h4>
              <p className="text-[10px] text-white/70 mt-1">{badge.description}</p>
              <Badge className="absolute -top-2 -right-2 text-[9px] uppercase">
                {badge.rarity}
              </Badge>
            </div>
          ))}
        </div>
      </div>

      {/* Completed + Scratch Card */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Completed Challenges */}
        <div className="card-brutal p-5 space-y-4">
          <h3 className="font-bold text-foreground flex items-center gap-2">
            <CheckCircle2 className="h-5 w-5 text-success" />
            Recently Completed
          </h3>
          <div className="space-y-3">
            {completed.map((c) => (
              <div key={c.id} className="flex items-center justify-between p-3 bg-secondary/50 rounded-xl">
                <div>
                  <p className="font-medium text-foreground">{c.title}</p>
                  <p className="text-xs text-muted-foreground">{c.completed}</p>
                </div>
                <Badge variant="success">{c.badge}</Badge>
              </div>
            ))}
          </div>
        </div>

        {/* Scratch Card Demo */}
        <div className="card-brutal p-5 space-y-4">
          <h3 className="font-bold text-foreground flex items-center gap-2">
            <Gift className="h-5 w-5 text-primary" />
            Your Rewards
          </h3>
          <div 
            onClick={() => setShowScratchCard(true)}
            className="relative h-40 rounded-xl overflow-hidden cursor-pointer group"
          >
            <div className="absolute inset-0 gradient-primary flex items-center justify-center">
              <div className="text-center text-white">
                <Sparkles className="h-10 w-10 mx-auto mb-2 animate-pulse" />
                <p className="font-bold text-lg">🎫 Scratch Card Available!</p>
                <p className="text-sm text-white/80">Tap to reveal your reward</p>
              </div>
            </div>
          </div>
          <p className="text-xs text-center text-muted-foreground">
            You have 2 unclaimed scratch cards
          </p>
        </div>
      </div>

      {/* Suggested Challenges */}
      <div className="card-brutal p-5 space-y-4">
        <h3 className="font-bold text-foreground flex items-center gap-2">
          <Sparkles className="h-5 w-5 text-info" />
          Suggested For You
        </h3>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
          {suggestedChallenges.map((s, i) => (
            <div 
              key={i}
              className="p-4 bg-secondary/50 rounded-xl border-2 border-dashed border-border hover:border-primary/40 transition-colors cursor-pointer"
            >
              <p className="font-medium text-foreground text-sm">{s.title}</p>
              <div className="flex items-center gap-2 mt-2">
                <Badge variant="info">{s.category}</Badge>
                <Badge variant={s.difficulty === 'Hard' ? 'destructive' : s.difficulty === 'Medium' ? 'warning' : 'success'}>
                  {s.difficulty}
                </Badge>
              </div>
              <p className="text-xs text-muted-foreground mt-2">Reward: {s.reward}</p>
            </div>
          ))}
        </div>
      </div>

      {/* New Challenge Modal */}
      <Modal
        isOpen={showNewChallenge}
        onClose={() => setShowNewChallenge(false)}
        title="Create New Challenge"
        size="md"
      >
        <div className="space-y-4">
          <div className="space-y-2">
            <label className="text-sm font-medium text-foreground">Challenge Title</label>
            <Input
              placeholder="e.g., No Zomato for 3 days"
              value={newChallenge.title}
              onChange={(e) => setNewChallenge({ ...newChallenge, title: e.target.value })}
              className="h-12 rounded-xl bg-secondary border-0"
            />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium text-foreground">Target</label>
              <Input
                placeholder="e.g., 500"
                value={newChallenge.target}
                onChange={(e) => setNewChallenge({ ...newChallenge, target: e.target.value })}
                className="h-12 rounded-xl bg-secondary border-0"
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium text-foreground">Duration (days)</label>
              <select 
                value={newChallenge.days}
                onChange={(e) => setNewChallenge({ ...newChallenge, days: e.target.value })}
                className="w-full h-12 px-3 rounded-xl bg-secondary border-0 text-foreground"
              >
                <option value="3">3 days</option>
                <option value="5">5 days</option>
                <option value="7">1 week</option>
                <option value="14">2 weeks</option>
              </select>
            </div>
          </div>
          <div className="pt-4">
            <Button
              onClick={handleCreateChallenge}
              disabled={!newChallenge.title.trim()}
              className="w-full h-12 gradient-primary text-white rounded-xl font-bold"
            >
              Start Challenge 🚀
            </Button>
          </div>
        </div>
      </Modal>

      {/* Scratch Card Modal */}
      <Modal
        isOpen={showScratchCard}
        onClose={() => { setShowScratchCard(false); setScratchRevealed(false); }}
        title="🎫 Your Scratch Card"
        size="sm"
      >
        <div className="text-center space-y-4">
          <div 
            onClick={handleScratch}
            className={cn(
              "relative h-48 rounded-xl overflow-hidden cursor-pointer mx-auto max-w-xs",
              scratchRevealed ? "bg-gradient-to-br from-yellow-400 to-orange-500" : "bg-gray-300"
            )}
          >
            {!scratchRevealed ? (
              <div className="absolute inset-0 flex items-center justify-center bg-gradient-to-br from-gray-400 to-gray-500">
                <div className="text-white text-center">
                  <p className="font-bold text-lg">✨ Scratch Here!</p>
                  <p className="text-sm">Tap to reveal</p>
                </div>
              </div>
            ) : (
              <div className="absolute inset-0 flex items-center justify-center text-white">
                <div className="text-center animate-fade-in">
                  <p className="text-5xl mb-2">🎉</p>
                  <p className="font-bold text-2xl">₹50 Cashback!</p>
                  <p className="text-sm mt-1">On your next UPI payment</p>
                </div>
              </div>
            )}
          </div>
          {scratchRevealed && (
            <Button className="w-full h-12 gradient-success text-white rounded-xl font-bold animate-fade-in">
              Claim Reward
            </Button>
          )}
        </div>
      </Modal>
    </div>
  );
}
