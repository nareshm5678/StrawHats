import { cn } from "@/lib/utils";
import { LucideIcon } from "lucide-react";

interface KPICardProps {
  title: string;
  value: string | number;
  icon: LucideIcon;
  trend?: number;
  trendLabel?: string;
  variant?: 'default' | 'primary' | 'success' | 'warning' | 'destructive';
  className?: string;
}

const variantStyles = {
  default: "bg-card",
  primary: "gradient-primary text-primary-foreground",
  success: "gradient-success text-success-foreground",
  warning: "gradient-warning text-warning-foreground",
  destructive: "bg-destructive text-destructive-foreground",
};

const iconStyles = {
  default: "bg-primary/10 text-primary",
  primary: "bg-white/20 text-white",
  success: "bg-white/20 text-white",
  warning: "bg-white/20 text-white",
  destructive: "bg-white/20 text-white",
};

export function KPICard({ 
  title, 
  value, 
  icon: Icon, 
  trend, 
  trendLabel,
  variant = 'default',
  className 
}: KPICardProps) {
  const isGradient = variant !== 'default';
  
  return (
    <div 
      className={cn(
        "rounded-xl p-5 shadow-card transition-all duration-300 hover:shadow-card-hover",
        variantStyles[variant],
        className
      )}
    >
      <div className="flex items-start justify-between">
        <div className="space-y-2">
          <p className={cn(
            "text-sm font-medium",
            isGradient ? "text-white/80" : "text-muted-foreground"
          )}>
            {title}
          </p>
          <p className={cn(
            "text-2xl font-bold tracking-tight",
            isGradient ? "text-white" : "text-foreground"
          )}>
            {typeof value === 'number' ? `₹${value.toLocaleString('en-IN')}` : value}
          </p>
          {trend !== undefined && (
            <div className="flex items-center gap-1">
              <span className={cn(
                "text-xs font-medium",
                trend >= 0 
                  ? (isGradient ? "text-white/90" : "text-success") 
                  : (isGradient ? "text-white/90" : "text-destructive")
              )}>
                {trend >= 0 ? '↑' : '↓'} {Math.abs(trend)}%
              </span>
              {trendLabel && (
                <span className={cn(
                  "text-xs",
                  isGradient ? "text-white/60" : "text-muted-foreground"
                )}>
                  {trendLabel}
                </span>
              )}
            </div>
          )}
        </div>
        <div className={cn(
          "rounded-xl p-3",
          iconStyles[variant]
        )}>
          <Icon className="h-5 w-5" />
        </div>
      </div>
    </div>
  );
}
