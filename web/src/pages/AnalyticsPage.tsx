import { useEffect, useState } from 'react';
import { analyticsApi } from '@/api/analytics';
import { accountsApi } from '@/api/accounts';
import type { Account } from '@/types';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { formatCurrency } from '@/lib/format';
import { Wallet, CreditCard, PiggyBank, TrendingUp } from 'lucide-react';
import { DateRangeFilter } from '@/components/DateRangeFilter';
import {
  PieChart,
  Pie,
  Cell,
  ResponsiveContainer,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  Legend,
} from 'recharts';

const getAccountIcon = (type: string) => {
  switch (type) {
    case 'cash': return Wallet;
    case 'card': return CreditCard;
    case 'savings': return PiggyBank;
    case 'investment': return TrendingUp;
    default: return Wallet;
  }
};

interface CategoryData {
  category_id: number;
  category_name: string;
  category_color: string;
  amount: number;
  percentage: number;
}

interface PeriodData {
  period: string;
  label: string;
  income: number;
  expense: number;
}

export function AnalyticsPage() {
  const [categoryData, setCategoryData] = useState<CategoryData[]>([]);
  const [periodData, setPeriodData] = useState<PeriodData[]>([]);
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [type, setType] = useState<'expense' | 'income'>('expense');
  const [accountFilter, setAccountFilter] = useState<string>('all');
  const [dateRange, setDateRange] = useState<{ start_date: string; end_date: string } | null>(null);

  useEffect(() => {
    accountsApi.getAll().then(setAccounts).catch(console.error);
  }, []);

  useEffect(() => {
    const fetchData = async () => {
      setLoading(true);
      try {
        const accountId = accountFilter !== 'all' ? parseInt(accountFilter) : undefined;
        const [categoryRes, periodRes] = await Promise.all([
          analyticsApi.getByCategory({ 
            type, 
            account_id: accountId,
            start_date: dateRange?.start_date,
            end_date: dateRange?.end_date,
          }),
          analyticsApi.getByPeriod({ period: 'monthly', months: 6, account_id: accountId }),
        ]);
        setCategoryData(categoryRes.data || []);
        setTotal(categoryRes.total || 0);
        setPeriodData(periodRes || []);
      } catch (error) {
        console.error('Failed to fetch analytics:', error);
      } finally {
        setLoading(false);
      }
    };
    fetchData();
  }, [type, accountFilter, dateRange]);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-bold text-gray-900">Аналитика</h1>
        <p className="text-gray-500">Статистика ваших финансов</p>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-4 items-center">
        <Tabs value={type} onValueChange={(v) => setType(v as typeof type)}>
          <TabsList>
            <TabsTrigger value="expense">Расходы</TabsTrigger>
            <TabsTrigger value="income">Доходы</TabsTrigger>
          </TabsList>
        </Tabs>

        <DateRangeFilter onChange={setDateRange} />

        <Select value={accountFilter} onValueChange={setAccountFilter}>
          <SelectTrigger className="w-[180px]">
            <SelectValue placeholder="Все счета" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="all">Все счета</SelectItem>
            {accounts.map((account) => {
              const Icon = getAccountIcon(account.account_type);
              return (
                <SelectItem key={account.id} value={account.id.toString()}>
                  <div className="flex items-center gap-2">
                    <Icon className="w-4 h-4" style={{ color: account.color }} />
                    {account.name}
                  </div>
                </SelectItem>
              );
            })}
          </SelectContent>
        </Select>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Pie Chart - By Category */}
        <Card>
          <CardHeader>
            <CardTitle>По категориям</CardTitle>
          </CardHeader>
          <CardContent>
            {loading ? (
              <div className="h-64 flex items-center justify-center">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
              </div>
            ) : categoryData.length === 0 ? (
              <div className="h-64 flex items-center justify-center text-gray-500">
                Нет данных за этот период
              </div>
            ) : (
              <>
                <div className="h-64 min-h-[256px]">
                  <ResponsiveContainer width="100%" height="100%" minWidth={200} minHeight={200}>
                    <PieChart>
                      <Pie
                        data={categoryData}
                        dataKey="amount"
                        nameKey="category_name"
                        cx="50%"
                        cy="50%"
                        outerRadius={80}
                        label={({ category_name, percentage }) =>
                          `${category_name} (${percentage}%)`
                        }
                        labelLine={false}
                      >
                        {categoryData.map((entry, index) => (
                          <Cell key={index} fill={entry.category_color} />
                        ))}
                      </Pie>
                      <Tooltip
                        formatter={(value: number) => formatCurrency(value, 'KZT')}
                      />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
                <div className="mt-4 space-y-2">
                  {categoryData.slice(0, 5).map((item) => (
                    <div key={item.category_id} className="flex items-center justify-between">
                      <div className="flex items-center gap-2">
                        <div
                          className="w-3 h-3 rounded-full"
                          style={{ backgroundColor: item.category_color }}
                        />
                        <span className="text-sm">{item.category_name}</span>
                      </div>
                      <div className="text-sm font-medium">
                        {formatCurrency(item.amount, 'KZT')} ({item.percentage}%)
                      </div>
                    </div>
                  ))}
                </div>
                <div className="mt-4 pt-4 border-t">
                  <div className="flex justify-between font-semibold">
                    <span>Итого</span>
                    <span>{formatCurrency(total, 'KZT')}</span>
                  </div>
                </div>
              </>
            )}
          </CardContent>
        </Card>

        {/* Bar Chart - Monthly Trend */}
        <Card>
          <CardHeader>
            <CardTitle>Динамика по месяцам</CardTitle>
          </CardHeader>
          <CardContent>
            {loading ? (
              <div className="h-80 flex items-center justify-center">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
              </div>
            ) : periodData.length === 0 ? (
              <div className="h-64 flex items-center justify-center text-gray-500">
                Нет данных
              </div>
            ) : (
              <div className="h-80 min-h-[320px]">
                <ResponsiveContainer width="100%" height="100%" minWidth={200} minHeight={200}>
                  <BarChart data={periodData}>
                    <XAxis dataKey="label" tick={{ fontSize: 12 }} />
                    <YAxis tick={{ fontSize: 12 }} />
                    <Tooltip
                      formatter={(value: number) => formatCurrency(value, 'KZT')}
                    />
                    <Legend />
                    <Bar dataKey="income" name="Доходы" fill="#22c55e" radius={[4, 4, 0, 0]} />
                    <Bar dataKey="expense" name="Расходы" fill="#ef4444" radius={[4, 4, 0, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}

