import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { analyticsApi, type SummaryData } from '@/api/analytics';
import { accountsApi } from '@/api/accounts';
import { budgetsApi, type BudgetWithProgress } from '@/api/budgets';
import type { Account } from '@/types';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { formatCurrency } from '@/lib/format';
import {
  Wallet,
  CreditCard,
  PiggyBank,
  TrendingUp,
  ArrowUpRight,
  ArrowDownRight,
  PieChart as PieChartIcon,
  Target,
  AlertTriangle,
  Info
} from 'lucide-react';
import {
  Tooltip,
  TooltipContent,
  TooltipTrigger,
} from '@/components/ui/tooltip';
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
  Tooltip as RechartsTooltip,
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
  category_icon?: string;
  parent_id: number | null;
  parent_name?: string;
  parent_color?: string;
  parent_icon?: string;
  amount: number;
  percentage: number;
}

interface GroupedCategory {
  id: number | string;
  name: string;
  color: string;
  icon?: string;
  amount: number;
  percentage: number;
  subcategories: CategoryData[];
}

interface PeriodData {
  period: string;
  label: string;
  income: number;
  expense: number;
}

export function AnalyticsPage() {
  const { t } = useTranslation();
  const [categoryData, setCategoryData] = useState<CategoryData[]>([]);
  const [periodData, setPeriodData] = useState<PeriodData[]>([]);
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [budgets, setBudgets] = useState<BudgetWithProgress[]>([]);
  const [summary, setSummary] = useState<SummaryData | null>(null);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [type, setType] = useState<'expense' | 'income'>('expense');
  const [accountFilter, setAccountFilter] = useState<string>('all');
  const [dateRange, setDateRange] = useState<{ start_date: string; end_date: string } | null>(null);

  useEffect(() => {
    Promise.all([
      accountsApi.getAll(),
      budgetsApi.getAll()
    ]).then(([accountsData, budgetsData]) => {
      setAccounts(accountsData);
      setBudgets(budgetsData);
    }).catch(console.error);
  }, []);

  useEffect(() => {
    const fetchData = async () => {
      setLoading(true);
      try {
        const accountId = accountFilter !== 'all' ? parseInt(accountFilter) : undefined;
        const [categoryRes, periodRes, summaryRes] = await Promise.all([
          analyticsApi.getByCategory({
            type,
            account_id: accountId,
            start_date: dateRange?.start_date,
            end_date: dateRange?.end_date,
          }),
          analyticsApi.getByPeriod({ period: 'monthly', months: 6, account_id: accountId }),
          analyticsApi.getSummary({
            start_date: dateRange?.start_date,
            end_date: dateRange?.end_date,
          }),
        ]);
        setCategoryData(categoryRes.data || []);
        setTotal(categoryRes.total || 0);
        setPeriodData(periodRes || []);
        setSummary(summaryRes);
      } catch (error) {
        console.error('Failed to fetch analytics:', error);
      } finally {
        setLoading(false);
      }
    };
    fetchData();
  }, [type, accountFilter, dateRange]);

  const savingsRate = summary && summary.income > 0
    ? ((summary.balance / summary.income) * 100).toFixed(1)
    : '0';

  // Group categories by parent
  const groupedCategories: GroupedCategory[] = (() => {
    const groups: Map<string, GroupedCategory> = new Map();

    categoryData.forEach((item) => {
      if (item.parent_id) {
        // This is a subcategory
        const parentKey = `parent-${item.parent_id}`;
        if (!groups.has(parentKey)) {
          groups.set(parentKey, {
            id: parentKey,
            name: item.parent_name || 'Unknown',
            color: item.parent_color || item.category_color,
            icon: item.parent_icon,
            amount: 0,
            percentage: 0,
            subcategories: [],
          });
        }
        const group = groups.get(parentKey)!;
        group.subcategories.push(item);
        group.amount += item.amount;
      } else {
        // This is a top-level category
        const key = `cat-${item.category_id}`;
        if (!groups.has(key)) {
          groups.set(key, {
            id: item.category_id,
            name: item.category_name,
            color: item.category_color,
            icon: item.category_icon,
            amount: item.amount,
            percentage: item.percentage,
            subcategories: [],
          });
        }
      }
    });

    // Calculate percentages for groups
    const result = Array.from(groups.values());
    result.forEach((group) => {
      group.percentage = total > 0 ? Math.round((group.amount / total) * 1000) / 10 : 0;
      // Sort subcategories by amount
      group.subcategories.sort((a, b) => b.amount - a.amount);
    });

    // Sort groups by amount
    return result.sort((a, b) => b.amount - a.amount);
  })();

  const activeBudgets = budgets.filter(b => b.period === 'monthly');
  const exceededBudgets = activeBudgets.filter(b => b.exceeded);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-bold text-foreground">{t('analytics.title')}</h1>
        <p className="text-muted-foreground">{t('analytics.subtitle')}</p>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-4 items-center">
        <Tabs value={type} onValueChange={(v) => setType(v as typeof type)}>
          <TabsList>
            <TabsTrigger value="expense">{t('transactions.expense')}</TabsTrigger>
            <TabsTrigger value="income">{t('transactions.income')}</TabsTrigger>
          </TabsList>
        </Tabs>

        <DateRangeFilter onChange={setDateRange} />

        <Select value={accountFilter} onValueChange={setAccountFilter}>
          <SelectTrigger className="w-[180px]">
            <SelectValue placeholder={t('common.all')} />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="all">{t('common.all')}</SelectItem>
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

      {/* Summary Cards */}
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-4">
        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground flex items-center gap-1">
                  {t('analytics.income')}
                  <Tooltip>
                    <TooltipTrigger asChild>
                      <button type="button" className="inline-flex">
                        <Info className="h-3.5 w-3.5 text-muted-foreground/70 cursor-help" />
                      </button>
                    </TooltipTrigger>
                    <TooltipContent className="max-w-[200px]">
                      {t('analytics.incomeTooltip')}
                    </TooltipContent>
                  </Tooltip>
                </p>
                <p className="text-2xl font-bold text-green-600">
                  {formatCurrency(summary?.income || 0)}
                </p>
              </div>
              <div className="h-12 w-12 rounded-full bg-green-100 flex items-center justify-center">
                <ArrowUpRight className="h-6 w-6 text-green-600" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground flex items-center gap-1">
                  {t('analytics.expenses')}
                  <Tooltip>
                    <TooltipTrigger asChild>
                      <button type="button" className="inline-flex">
                        <Info className="h-3.5 w-3.5 text-muted-foreground/70 cursor-help" />
                      </button>
                    </TooltipTrigger>
                    <TooltipContent className="max-w-[200px]">
                      {t('analytics.expensesTooltip')}
                    </TooltipContent>
                  </Tooltip>
                </p>
                <p className="text-2xl font-bold text-red-600">
                  {formatCurrency(summary?.expense || 0)}
                </p>
                {(summary?.cashback || 0) > 0 && (
                  <p className="text-xs text-green-600 mt-1">
                    {t('analytics.cashbackEarned')}: +{formatCurrency(summary?.cashback || 0)}
                  </p>
                )}
              </div>
              <div className="h-12 w-12 rounded-full bg-red-100 flex items-center justify-center">
                <ArrowDownRight className="h-6 w-6 text-red-600" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground flex items-center gap-1">
                  {t('analytics.savings')}
                  <Tooltip>
                    <TooltipTrigger asChild>
                      <button type="button" className="inline-flex">
                        <Info className="h-3.5 w-3.5 text-muted-foreground/70 cursor-help" />
                      </button>
                    </TooltipTrigger>
                    <TooltipContent className="max-w-[200px]">
                      {t('analytics.savingsTooltip')}
                    </TooltipContent>
                  </Tooltip>
                </p>
                <p className={`text-2xl font-bold ${(summary?.balance || 0) >= 0 ? 'text-blue-600' : 'text-red-600'}`}>
                  {formatCurrency(summary?.balance || 0)}
                </p>
              </div>
              <div className="h-12 w-12 rounded-full bg-blue-100 flex items-center justify-center">
                <PiggyBank className="h-6 w-6 text-blue-600" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-muted-foreground flex items-center gap-1">
                  {t('analytics.savingsRate')}
                  <Tooltip>
                    <TooltipTrigger asChild>
                      <button type="button" className="inline-flex">
                        <Info className="h-3.5 w-3.5 text-muted-foreground/70 cursor-help" />
                      </button>
                    </TooltipTrigger>
                    <TooltipContent className="max-w-[250px]">
                      {t('analytics.savingsRateTooltip')}
                    </TooltipContent>
                  </Tooltip>
                </p>
                <p className={`text-2xl font-bold ${parseFloat(savingsRate) >= 20 ? 'text-green-600' : parseFloat(savingsRate) >= 0 ? 'text-yellow-600' : 'text-red-600'}`}>
                  {savingsRate}%
                </p>
              </div>
              <div className="h-12 w-12 rounded-full bg-purple-100 flex items-center justify-center">
                <Target className="h-6 w-6 text-purple-600" />
              </div>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Budget vs Actual */}
      {activeBudgets.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2">
              <Target className="h-5 w-5" />
              {t('analytics.budgetVsActual')}
              {exceededBudgets.length > 0 && (
                <span className="ml-2 px-2 py-1 text-xs bg-red-100 text-red-700 rounded-full flex items-center gap-1">
                  <AlertTriangle className="h-3 w-3" />
                  {exceededBudgets.length} {t('analytics.exceeded')}
                </span>
              )}
            </CardTitle>
          </CardHeader>
          <CardContent>
            <div className="space-y-4">
              {activeBudgets.map((budget) => {
                const percentage = Math.min(budget.progress_percentage, 100);
                const isExceeded = budget.exceeded;
                return (
                  <div key={budget.id} className="space-y-2">
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-2">
                        <div
                          className="w-3 h-3 rounded-full"
                          style={{ backgroundColor: budget.category.color }}
                        />
                        <span className="font-medium">{budget.category.name}</span>
                      </div>
                      <div className="text-sm text-right">
                        <span className={isExceeded ? 'text-red-600 font-semibold' : ''}>
                          {formatCurrency(budget.spent_amount)}
                        </span>
                        <span className="text-muted-foreground"> / {formatCurrency(budget.amount)}</span>
                      </div>
                    </div>
                    <div className="h-2 bg-gray-100 rounded-full overflow-hidden">
                      <div
                        className={`h-full rounded-full transition-all ${
                          isExceeded ? 'bg-red-500' : percentage > 80 ? 'bg-yellow-500' : 'bg-green-500'
                        }`}
                        style={{ width: `${percentage}%` }}
                      />
                    </div>
                    <div className="flex justify-between text-xs text-muted-foreground">
                      <span>{budget.progress_percentage.toFixed(0)}% {t('analytics.used')}</span>
                      {!isExceeded && (
                        <span>{t('analytics.remaining')}: {formatCurrency(budget.remaining_amount)}</span>
                      )}
                      {isExceeded && (
                        <span className="text-red-600">{t('analytics.exceededBy')} {formatCurrency(budget.spent_amount - budget.amount)}</span>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          </CardContent>
        </Card>
      )}

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Pie Chart - By Category */}
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2">
              <PieChartIcon className="h-5 w-5" />
              {t('analytics.byCategory')}
            </CardTitle>
          </CardHeader>
          <CardContent>
            {loading ? (
              <div className="h-64 flex items-center justify-center">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
              </div>
            ) : categoryData.length === 0 ? (
              <div className="h-64 flex items-center justify-center text-muted-foreground">
                {t('analytics.noDataPeriod')}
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
                        label={({ percent }) => `${((percent ?? 0) * 100).toFixed(0)}%`}
                        labelLine={false}
                      >
                        {categoryData.map((entry, index) => (
                          <Cell key={index} fill={entry.category_color} />
                        ))}
                      </Pie>
                      <RechartsTooltip
                        formatter={(value) => formatCurrency(value as number)}
                      />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
                <div className="mt-4 pt-4 border-t">
                  <div className="flex justify-between font-semibold mb-4">
                    <span>{t('common.total')}</span>
                    <span>{formatCurrency(total)}</span>
                  </div>
                </div>
              </>
            )}
          </CardContent>
        </Card>

        {/* Category Breakdown Table */}
        <Card>
          <CardHeader>
            <CardTitle>{t('analytics.categoryBreakdown')}</CardTitle>
          </CardHeader>
          <CardContent>
            {loading ? (
              <div className="h-64 flex items-center justify-center">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
              </div>
            ) : groupedCategories.length === 0 ? (
              <div className="h-64 flex items-center justify-center text-muted-foreground">
                {t('analytics.noDataPeriod')}
              </div>
            ) : (
              <div className="space-y-1 max-h-80 overflow-y-auto">
                {groupedCategories.map((group, index) => (
                  <div key={group.id}>
                    {/* Parent/Main Category Row */}
                    <div className="flex items-center justify-between py-2 border-b">
                      <div className="flex items-center gap-3">
                        <span className="text-sm text-muted-foreground w-6">{index + 1}.</span>
                        <div
                          className="w-4 h-4 rounded-full"
                          style={{ backgroundColor: group.color }}
                        />
                        <span className="font-medium">{group.name}</span>
                      </div>
                      <div className="text-right">
                        <div className="font-semibold">{formatCurrency(group.amount)}</div>
                        <div className="text-xs text-muted-foreground">{group.percentage}%</div>
                      </div>
                    </div>
                    {/* Subcategories */}
                    {group.subcategories.length > 0 && (
                      <div className="ml-9 border-l-2 border-gray-100">
                        {group.subcategories.map((sub) => (
                          <div
                            key={sub.category_id}
                            className="flex items-center justify-between py-1.5 pl-3 text-sm"
                          >
                            <div className="flex items-center gap-2">
                              <div
                                className="w-3 h-3 rounded-full"
                                style={{ backgroundColor: sub.category_color }}
                              />
                              <span className="text-muted-foreground">{sub.category_name}</span>
                            </div>
                            <div className="text-right">
                              <span className="text-muted-foreground">{formatCurrency(sub.amount)}</span>
                            </div>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                ))}
              </div>
            )}
          </CardContent>
        </Card>
      </div>

      {/* Bar Chart - Monthly Trend */}
      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2">
            <TrendingUp className="h-5 w-5" />
            {t('analytics.monthlyTrends')}
          </CardTitle>
        </CardHeader>
        <CardContent>
          {loading ? (
            <div className="h-80 flex items-center justify-center">
              <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
            </div>
          ) : periodData.length === 0 ? (
            <div className="h-64 flex items-center justify-center text-muted-foreground">
              {t('common.noData')}
            </div>
          ) : (
            <div className="h-80 min-h-[320px]">
              <ResponsiveContainer width="100%" height="100%" minWidth={200} minHeight={200}>
                <BarChart data={periodData}>
                  <XAxis dataKey="label" tick={{ fontSize: 12 }} />
                  <YAxis tick={{ fontSize: 12 }} tickFormatter={(value) => `${(value / 1000).toFixed(0)}K`} />
                  <RechartsTooltip
                    formatter={(value) => formatCurrency(value as number)}
                  />
                  <Legend />
                  <Bar dataKey="income" name={t('analytics.income')} fill="#22c55e" radius={[4, 4, 0, 0]} />
                  <Bar dataKey="expense" name={t('analytics.expenses')} fill="#ef4444" radius={[4, 4, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Monthly Averages */}
      {periodData.length > 0 && (
        <Card>
          <CardHeader>
            <CardTitle>{t('analytics.monthlyAverages')}</CardTitle>
          </CardHeader>
          <CardContent>
            <div className="grid gap-4 md:grid-cols-3">
              <div className="text-center p-4 bg-green-50 rounded-lg">
                <p className="text-sm text-muted-foreground">{t('analytics.avgIncome')}</p>
                <p className="text-xl font-bold text-green-600">
                  {formatCurrency(periodData.reduce((sum, p) => sum + p.income, 0) / periodData.length)}
                </p>
                <p className="text-xs text-muted-foreground">{t('analytics.perMonth')}</p>
              </div>
              <div className="text-center p-4 bg-red-50 rounded-lg">
                <p className="text-sm text-muted-foreground">{t('analytics.avgExpense')}</p>
                <p className="text-xl font-bold text-red-600">
                  {formatCurrency(periodData.reduce((sum, p) => sum + p.expense, 0) / periodData.length)}
                </p>
                <p className="text-xs text-muted-foreground">{t('analytics.perMonth')}</p>
              </div>
              <div className="text-center p-4 bg-blue-50 rounded-lg">
                <p className="text-sm text-muted-foreground">{t('analytics.avgSavings')}</p>
                <p className="text-xl font-bold text-blue-600">
                  {formatCurrency(periodData.reduce((sum, p) => sum + (p.income - p.expense), 0) / periodData.length)}
                </p>
                <p className="text-xs text-muted-foreground">{t('analytics.perMonth')}</p>
              </div>
            </div>
          </CardContent>
        </Card>
      )}
    </div>
  );
}
