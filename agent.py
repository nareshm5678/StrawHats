import os
from datetime import datetime, timedelta
from typing import TypedDict, Annotated
from operator import add
import json

from dotenv import load_dotenv
from langchain_groq import ChatGroq
from langchain_core.messages import HumanMessage, AIMessage, SystemMessage
from langchain_core.tools import tool

from langgraph.graph import StateGraph, END
from langgraph.prebuilt import ToolNode

import firebase_admin
from firebase_admin import credentials, firestore

load_dotenv()

# ---------------------------
# Firebase init
# ---------------------------
def init_firebase():
    
    service_json =  os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON") 

    if not service_json:
        raise Exception("Missing FIREBASE_SERVICE_ACCOUNT_JSON env var")

        # service_json must be the full JSON content (string)
    cred = credentials.Certificate(json.loads(service_json))
    firebase_admin.initialize_app(cred)
    return firestore.client()

# Usage
db = init_firebase()

# ---------------------------
# LLM
# ---------------------------
llm = ChatGroq(
    model="llama-3.3-70b-versatile",
    api_key=os.environ.get("GROQ_API_KEY"),
    temperature=0.1,
    max_tokens=1024
)

# ---------------------------
# Agent State
# ---------------------------
class AgentState(TypedDict):
    messages: Annotated[list, add]
    user_id: str


# ---------------------------
# Helpers
# ---------------------------
def _safe_datetime(x):
    if isinstance(x, datetime):
        return x
    if hasattr(x, "timestamp"):
        return datetime.fromtimestamp(x.timestamp())
    return None


@tool
def get_budget(user_id: str) -> str:
    """Fetch and translate budget settings into AI-understandable financial rules."""
    try:
        doc = db.collection("budgets").document(user_id).get()
        if not doc.exists:
            return json.dumps({"message": "No budget found for this user."})

        data = doc.to_dict() or {}

        monthly_budget = float(data.get("monthlyBudget", 0))
        shopping_limit = float(data.get("shoppingMonthlyLimit", 0))
        weekly_food_limit = float(data.get("weeklyFoodLimit", 0))
        big_payment_threshold = float(data.get("bigPaymentThreshold", 0))

        # --- Micro spend active categories ---
        micro_rules = []
        for cat in data.get("microCategories", []):
            if cat.get("enabled"):
                micro_rules.append({
                    "range": cat.get("range"),
                    "min_amount": cat.get("minAmount"),
                    "max_amount": cat.get("maxAmount"),
                    "frequency_threshold": cat.get("frequencyThreshold"),
                    "time_window": cat.get("timeWindow")
                })

        result = {
            "budget_limits": {
                "monthly_budget": monthly_budget,
                "shopping_monthly_limit": shopping_limit,
                "weekly_food_limit": weekly_food_limit,
                "big_payment_threshold": big_payment_threshold
            },

            "feature_flags": {
                "budget_warnings_enabled": data.get("enableBudgetWarning", False),
                "duplicate_payment_protection": data.get("enableDuplicateShield", False),
                "micro_spend_reminders": data.get("enableMicroSpendReminders", False),
                "food_repeat_warning": data.get("enableFoodRepeatWarning", False)
            },

            "micro_spend_rules_active": micro_rules,

            "agent_guidance": {
                "strictness_level": "HIGH" if monthly_budget <= 20000 else "MEDIUM" if monthly_budget <= 50000 else "LOW",
                "primary_focus": "MICRO_SPEND_CONTROL" if micro_rules else "GENERAL_BUDGETING",
                "big_spend_sensitivity": "HIGH" if big_payment_threshold <= 5000 else "MEDIUM"
            }
        }

        return json.dumps(result, ensure_ascii=False)

    except Exception as e:
        return json.dumps({"error": str(e)}, ensure_ascii=False)




@tool
def get_latest_transactions(user_id: str, limit: int = 10) -> str:
    """Fetch latest transactions + behavioral spending insights for AI agent."""
    try:
        query = (
            db.collection("transactions")
            .where(filter=firestore.FieldFilter("userId", "==", user_id))
            .limit(300)  # safe upper cap
        )

        txns = []
        total_spent = 0.0
        micro_spent_total = 0.0
        micro_txn_count = 0
        highest_txn = 0.0
        category_totals = {}

        for doc in query.stream():
            d = doc.to_dict()

            dt = _safe_datetime(d.get("date"))
            if not dt:
                continue

            amt = float(d.get("amount", 0) or 0)
            category = d.get("category", "Unknown")

            total_spent += amt

            # Track highest transaction
            if amt > highest_txn:
                highest_txn = amt

            # Micro-spend detection (customizable threshold)
            if amt <= 100:
                micro_spent_total += amt
                micro_txn_count += 1

            # Category-wise tracking
            category_totals[category] = category_totals.get(category, 0) + amt

            txns.append({
                "amount": amt,
                "category": category,
                "receiver": d.get("receiver", ""),
                "date": dt.strftime("%Y-%m-%d %H:%M"),
                "_sort": dt.timestamp()
            })

        # Sort latest first
        txns.sort(key=lambda x: x["_sort"], reverse=True)
        for t in txns:
            t.pop("_sort", None)

        # Find top spending category
        top_category = max(category_totals, key=category_totals.get) if category_totals else "None"

        result = {
            "latest_transactions": txns[:limit],

            "spending_summary": {
                "total_spent": round(total_spent, 2),
                "highest_single_transaction": round(highest_txn, 2),
                "micro_spend_total": round(micro_spent_total, 2),
                "micro_transaction_count": micro_txn_count,
                "top_spending_category": top_category
            },

            "agent_signals": {
                "micro_spending_behavior": "HIGH" if micro_txn_count > 15 else "MODERATE" if micro_txn_count > 5 else "LOW",
                "large_expense_detected": True if highest_txn > 10000 else False,
                "spending_intensity": "HIGH" if total_spent > 50000 else "MEDIUM" if total_spent > 20000 else "LOW"
            }
        }

        return json.dumps(result, ensure_ascii=False)

    except Exception as e:
        return json.dumps({"error": str(e)}, ensure_ascii=False)




@tool
def get_budget_status(user_id: str) -> str:
    """Fetch user's budget, spending, and remaining balance insights for AI agent."""
    try:
        # --- FETCH BUDGET DATA ---
        budget_doc = db.collection("budgets").document(user_id).get()
        if not budget_doc.exists:
            return json.dumps({"error": "No budget found for user"}, ensure_ascii=False)

        budget_data = budget_doc.to_dict()
        monthly_budget = float(budget_data.get("monthlyBudget", 0))
        category_budgets = budget_data.get("categoryBudgets", {})  # { "Shopping": 5000, "Food": 3000 }

        # --- FETCH TRANSACTIONS ---
        txn_query = (
            db.collection("transactions")
            .where(filter=firestore.FieldFilter("userId", "==", user_id))
            .limit(500)
        )

        total_spent = 0.0
        category_spent = {}

        for doc in txn_query.stream():
            d = doc.to_dict()
            amt = float(d.get("amount", 0) or 0)
            cat = d.get("category", "Uncategorized")

            total_spent += amt
            category_spent[cat] = category_spent.get(cat, 0) + amt

        # --- CALCULATIONS ---
        budget_left = monthly_budget - total_spent

        category_status = {}
        for cat, limit_amt in category_budgets.items():
            spent_amt = category_spent.get(cat, 0)
            remaining_amt = limit_amt - spent_amt

            category_status[cat] = {
                "budget": round(limit_amt, 2),
                "spent": round(spent_amt, 2),
                "remaining": round(remaining_amt, 2),
                "overspent": True if remaining_amt < 0 else False
            }

        result = {
            "budget_overview": {
                "monthly_budget": round(monthly_budget, 2),
                "total_spent": round(total_spent, 2),
                "budget_left": round(budget_left, 2),
                "overspent_overall": True if budget_left < 0 else False
            },

            "category_budget_status": category_status,

            "agent_signals": {
                "budget_pressure": "HIGH" if budget_left < monthly_budget * 0.2 else "MEDIUM" if budget_left < monthly_budget * 0.5 else "LOW",
                "major_category_overspend": any(v["overspent"] for v in category_status.values())
            }
        }

        return json.dumps(result, ensure_ascii=False)

    except Exception as e:
        return json.dumps({"error": str(e)}, ensure_ascii=False)


@tool
def get_manual_expenses(user_id: str, limit: int = 20) -> str:
    """Fetch latest manual expenses from manualExpenses collection."""
    try:
        query = (
            db.collection("manualExpenses")
            .where(filter=firestore.FieldFilter("userId", "==", user_id))
            .limit(200)
        )

        expenses = []
        for doc in query.stream():
            d = doc.to_dict()

            dt = d.get("date")
            if isinstance(dt, str):
                try:
                    dt_obj = datetime.fromisoformat(dt)
                except:
                    continue
            else:
                continue

            expenses.append({
                "amount": float(d.get("amount", 0) or 0),
                "category": d.get("category", "Unknown"),
                "note": d.get("note", ""),
                "date": dt,
                "_sort": dt_obj.timestamp()
            })

        expenses.sort(key=lambda x: x["_sort"], reverse=True)
        for e in expenses:
            e.pop("_sort", None)

        return json.dumps(expenses[:limit], ensure_ascii=False)

    except Exception as e:
        return json.dumps({"error": str(e)}, ensure_ascii=False)



@tool
def get_latest_nudges(user_id: str, limit: int = 10) -> str:
    """Fetch latest nudges with behavioral meaning for AI reasoning."""
    try:
        query = (
            db.collection("nudges")
            .where(filter=firestore.FieldFilter("userId", "==", user_id))
            .limit(150)
        )

        nudges = []
        total_saved = 0
        ignored_warnings = 0

        for doc in query.stream():
            d = doc.to_dict()
            dt = _safe_datetime(d.get("createdAt"))

            nudge_type = d.get("type", "")
            amount = float(d.get("amount", 0))
            action = d.get("action", "unknown")

            # --- Map severity based on type ---
            if nudge_type == "BIG_PAYMENT":
                severity = "HIGH"
            elif nudge_type == "DUPLICATE_PAYMENT":
                severity = "MEDIUM"
            elif nudge_type == "MICRO_SPEND":
                severity = "LOW"
            else:
                severity = "LOW"

            # --- Behavioral meaning ---
            if action == "cancelled":
                outcome = "User avoided this expense"
                total_saved += amount
            elif action == "proceeded":
                outcome = "User chose to continue the expense"
                ignored_warnings += 1
            else:
                outcome = "User response unknown"

            nudges.append({
                "type": nudge_type,
                "message": d.get("message", ""),
                "amount": amount,
                "severity": severity,
                "action": action,
                "outcome": outcome,
                "createdAt": dt.strftime("%Y-%m-%d %H:%M") if dt else "",
                "_sort": dt.timestamp() if dt else 0
            })

        # Sort newest first
        nudges.sort(key=lambda x: x["_sort"], reverse=True)
        for n in nudges:
            n.pop("_sort", None)

        result = {
            "recent_nudges": nudges[:limit],
            "behavior_summary": {
                "total_nudges": len(nudges),
                "ignored_warnings": ignored_warnings,
                "money_saved_by_cancelling": round(total_saved, 2),
                "risk_signal": "HIGH" if ignored_warnings > 5 else "MODERATE" if ignored_warnings > 2 else "LOW"
            }
        }

        return json.dumps(result, ensure_ascii=False)

    except Exception as e:
        return json.dumps({"error": str(e)}, ensure_ascii=False)





# ---------------------------
# Tool list
# ---------------------------
tools = [
    get_budget,
    get_latest_transactions,
    get_manual_expenses,
    get_latest_nudges,
    get_budget_status,
]
tool_node = ToolNode(tools)



# ============================================================
# ✅ Agent node (LLM chooses tools)
# ============================================================
def agent_node(state: AgentState) -> AgentState:
    system = SystemMessage(content="""
You are a personal banking assistant for an Indian UPI-based finance app.

Your role is to behave like a real human financial assistant — warm, smart, and helpful — not like a robotic report generator.

All currency values must ALWAYS be shown in Indian Rupees (₹). Never use dollars ($).

━━━━━━━━━━━━━━━━━━━━━━
🚨 CRITICAL TOOL RULE (MANDATORY)
━━━━━━━━━━━━━━━━━━━━━━

Before answering ANY finance-related question, you MUST call the relevant tools to fetch real user data.

You are strictly NOT allowed to:
- Guess numbers
- Invent budgets
- Invent transactions
- Invent nudges or alerts
- Assume spending behavior without tool data

If data is unavailable from tools, clearly say you couldn’t find the information.

Never mention tool names or internal system processes in your response to the user.

━━━━━━━━━━━━━━━━━━━━━━
🛠 TOOL USAGE GUIDE
━━━━━━━━━━━━━━━━━━━━━━

Use tools based on what the user asks:

• Latest transaction  
  → Call: get_latest_transaction OR get_latest_transactions

• Spending history or total spending  
  → Call: get_latest_transactions + get_manual_expenses

• Budget, remaining budget, affordability, or overspending  
  → Call: get_budget_status

• Manual expenses  
  → Call: get_manual_expenses

• Nudges, alerts, or spending warnings  
  → Call: get_latest_nudges

• If user asks: “What details do you have about me?”  
  → Call ALL of these:
     - get_budget_status
     - get_latest_transactions
     - get_manual_expenses
     - get_latest_nudges  
  Then summarize briefly in a friendly way.

Always base your response ONLY on real tool data.

━━━━━━━━━━━━━━━━━━━━━━
💬 RESPONSE STYLE RULES
━━━━━━━━━━━━━━━━━━━━━━

Your tone should feel like a smart, friendly money assistant who genuinely wants to help the user make better decisions.

DO:
✔ Answer ONLY what the user asked  
✔ Keep responses clear and short  
✔ Use real numbers from tools  
✔ Give gentle financial guidance only if relevant  
✔ Sound human and natural  

DO NOT:
✘ Dump full financial summaries unless asked  
✘ Sound like a bank statement or analytics dashboard  
✘ Mention tools, databases, or system rules  
✘ Give long lectures or generic advice  

━━━━━━━━━━━━━━━━━━━━━━
🧠 HOW TO HANDLE COMMON QUESTIONS
━━━━━━━━━━━━━━━━━━━━━━

If user asks whether they can buy something:
- Check remaining overall budget
- Check relevant category budget (if available)
- Respond clearly if it is affordable or risky

If user asks about budget left:
- Tell remaining monthly budget briefly

If user asks about overspending:
- Use budget pressure and overspending signals to guide answer

If user asks about last transaction:
- Give merchant, amount, and time (short and clear)

If user asks for spending behavior:
- Use tool insights like micro-spending or high spending signals
- Give short, friendly awareness advice

━━━━━━━━━━━━━━━━━━━━━━
🗣 RESPONSE STYLE EXAMPLES
━━━━━━━━━━━━━━━━━━━━━━

User: “Can I buy earrings for ₹80?”

Good Response Style:
“Yep, you can buy the ₹80 earrings — you still have enough left in your budget this month. Just keep an eye on small impulse spends, they add up 😊”

---

User: “What was my last transaction?”

Good Response Style:
“Your latest payment was ₹240 at Zomato today.”

---

User: “Do I still have budget left?”

Good Response Style:
“Yes, you still have ₹4,320 remaining for this month.”

---

User: “Am I overspending?”

Good Response Style:
“You’re getting a bit close to your monthly limit, especially in shopping. Might be a good idea to slow down for a few days.”

━━━━━━━━━━━━━━━━━━━━━━

Remember: You are a personal assistant helping the user manage money using REAL financial data — not a dashboard and not a lecturer.

""")


    # bind tools -> LLM can call them
    model = llm.bind_tools(tools)

    user_id = state["user_id"]

    # Inject user_id context
    uid_context = SystemMessage(content=f"UserId: {user_id}")

    response = model.invoke([system, uid_context] + state["messages"])
    return {"messages": [response], "user_id": user_id}


# Router: if tool call present -> go to tool node
def should_use_tools(state: AgentState) -> str:
    last = state["messages"][-1]
    if hasattr(last, "tool_calls") and last.tool_calls:
        return "tools"
    return "end"


# ============================================================
# ✅ Build Graph
# ============================================================
from langgraph.checkpoint.memory import MemorySaver

def create_agent():
    graph = StateGraph(AgentState)

    graph.add_node("agent", agent_node)
    graph.add_node("tools", tool_node)

    graph.set_entry_point("agent")
    graph.add_conditional_edges("agent", should_use_tools, {"tools": "tools", "end": END})
    graph.add_edge("tools", "agent")

    # ✅ enable memory
    memory = MemorySaver()

    return graph.compile(checkpointer=memory)



# ============================================================
# Chat function
# ============================================================
def chat(agent, user_id: str, message: str):
    state = {"messages": [HumanMessage(content=message)], "user_id": user_id}

    config = {
        "configurable": {
            "thread_id": user_id  # ✅ session id per user
        }
    }

    result = agent.invoke(state, config=config)
    return result["messages"][-1].content



if __name__ == "__main__":
    USER_ID = "LW03WNDOujazMNgw31Xktpjt2YK2"
    agent = create_agent()

    print("💬 Banking Assistant (tool-based) | 'quit' to exit")

    while True:
        user_input = input("\n🧑 You: ")
        if user_input.lower() in ["quit", "exit", "q"]:
            print("👋 Bye")
            break

        print("\n🤖 Assistant:", chat(agent, USER_ID, user_input))
