import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';
import { topMerchantsData } from '@/data/mockData';

type MerchantPoint = (typeof topMerchantsData)[number];

export function TopMerchantsChart({ data }: { data?: MerchantPoint[] }) {
  const series = data && data.length ? data : topMerchantsData;
  return (
    <div className="bg-card rounded-xl p-5 shadow-card">
      <h3 className="text-base font-semibold text-foreground mb-4">Top Merchants</h3>
      <div className="h-64">
        <ResponsiveContainer width="100%" height="100%">
          <BarChart data={series} layout="vertical">
            <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" horizontal={false} />
            <XAxis 
              type="number" 
              stroke="hsl(var(--muted-foreground))" 
              fontSize={12}
              tickLine={false}
              tickFormatter={(value) => `₹${(value / 1000).toFixed(0)}k`}
            />
            <YAxis 
              type="category" 
              dataKey="merchant" 
              stroke="hsl(var(--muted-foreground))" 
              fontSize={12}
              tickLine={false}
              width={80}
            />
            <Tooltip 
              contentStyle={{ 
                backgroundColor: 'hsl(var(--card))',
                border: '1px solid hsl(var(--border))',
                borderRadius: '12px',
                boxShadow: 'var(--shadow-lg)'
              }}
              formatter={(value: number) => [`₹${value.toLocaleString('en-IN')}`, 'Spent']}
            />
            <Bar 
              dataKey="amount" 
              fill="hsl(var(--primary))" 
              radius={[0, 8, 8, 0]}
            />
          </BarChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
}
