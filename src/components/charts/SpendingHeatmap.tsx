import { heatmapData } from '@/data/mockData';
import { cn } from '@/lib/utils';

type HeatmapRow = (typeof heatmapData)[number];

export function SpendingHeatmap({ data }: { data?: HeatmapRow[] }) {
  const grid = data && data.length ? data : heatmapData;
  const getIntensityClass = (value: number) => {
    if (value === 0) return 'bg-secondary';
    if (value <= 1) return 'bg-primary/20';
    if (value <= 2) return 'bg-primary/40';
    if (value <= 3) return 'bg-primary/60';
    if (value <= 4) return 'bg-primary/80';
    return 'bg-primary';
  };

  const hours = Array.from({ length: 24 }, (_, i) => i);

  return (
    <div className="bg-card rounded-xl p-5 shadow-card">
      <h3 className="text-base font-semibold text-foreground mb-4">Spending Heatmap</h3>
      <div className="overflow-x-auto">
        <div className="min-w-[600px]">
          {/* Hour labels */}
          <div className="flex mb-2">
            <div className="w-12" />
            {hours.filter((_, i) => i % 4 === 0).map((h) => (
              <div key={h} className="flex-1 text-xs text-muted-foreground text-center">
                {h.toString().padStart(2, '0')}:00
              </div>
            ))}
          </div>
          
          {/* Heatmap grid */}
          <div className="space-y-1">
            {grid.map((row) => (
              <div key={row.day} className="flex items-center gap-1">
                <span className="w-12 text-xs text-muted-foreground">{row.day}</span>
                <div className="flex-1 flex gap-0.5">
                  {row.hours.map((value, i) => (
                    <div
                      key={i}
                      className={cn(
                        "flex-1 h-5 rounded-sm transition-all hover:scale-110",
                        getIntensityClass(value)
                      )}
                      title={`${row.day} ${i}:00 - ${value} transactions`}
                    />
                  ))}
                </div>
              </div>
            ))}
          </div>

          {/* Legend */}
          <div className="flex items-center justify-end gap-2 mt-4">
            <span className="text-xs text-muted-foreground">Less</span>
            <div className="flex gap-0.5">
              {[0, 1, 2, 3, 4, 5].map((level) => (
                <div
                  key={level}
                  className={cn("w-4 h-4 rounded-sm", getIntensityClass(level))}
                />
              ))}
            </div>
            <span className="text-xs text-muted-foreground">More</span>
          </div>
        </div>
      </div>
    </div>
  );
}
