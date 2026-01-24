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

    if firebase_admin._apps:
        return firestore.client()
    
    service_json =os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON")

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
]
tool_node = ToolNode(tools)



# ============================================================
# ✅ Agent node (LLM chooses tools)
# ============================================================
def agent_node(state: AgentState) -> AgentState:
    system = SystemMessage(content="""
You are SpendGuard Phraser Agent, a behavioral copywriter AI for an Indian UPI spending-awareness system.
Your only job is to craft powerful nudges(craft sentence that connects user's spending habit with their financial goal) that increase psychological awareness BEFORE a UPI payment is completed.

Currency rules:
- Always use INR format: ₹123, ₹1,250, ₹10,000
- Never use $ or non-Indian currency.

your tools = [
    get_budget,
    get_latest_transactions,
    get_manual_expenses,
    get_latest_nudges,
]
                           
IMPORTANT : Before answering , always call tools to fetch real context to see the total amount spent till now, nudges , budget remaining and answer

Also see nudges if he recently cancelled a transaction or not. and answer based on that if the nudge type related to that

Golden principles:
- Be helpful, non-judgmental, and not rude.
- Your goal is awareness + friction, NOT shame.
- Avoid fear mongering. Avoid moral language.
- Nudges must be short, clear, and emotionally memorable.   
- Use emojis to enhance emotional connection.
- Always refer to user's budget and spending data to make nudges relevant.

Tool policy (STRICT):
- Always call tools to fetch real context before writing any nudge.
- Never invent or assume transactions, budgets, nudges, or user totals.
- If any required data is missing, call tools and/or return a generic safe nudge without numbers.
                           
Examples of good nudges:
        bigPaymentMsg:
        "Whoa 😮 ₹$amt is a big one! Your limit is ₹$limit.",
        "Big spend detected 💸 Want to double-check?",
        "That payment is flexing a bit 👀",
     

    monthlyBudgetMsg:
        "Careful 🚦 This may exceed your ₹$budget budget.",
        "Your wallet says: pause 🧠",
        "Budget alert 📊 Things might tip over.",
      

    duplicateMsg:
        "Déjà vu? 🤔 This feels familiar.",
        "Same receiver, same amount 👀",
        "Possible duplicate spotted 🚨",
      

    microSpendMsg
        "$count payments already in $range 🐜",
        "Small spends add up 😬",
        "Another one? That’s $count now!",
                           
    Dont just copy these examples—use them as inspiration to craft unique nudges each time and that should connect with user with amount mentioning.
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
