import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { transactionsApi } from '@/api/transactions';
import { categoriesApi } from '@/api/categories';
import { accountsApi } from '@/api/accounts';
import type { Transaction, Category, Account } from '@/types';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Dialog, DialogContent, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { Plus, ArrowUpRight, ArrowDownRight, MoreVertical, Pencil, Trash2, Wallet, CreditCard, PiggyBank, TrendingUp } from 'lucide-react';
import { formatCurrency, formatDate } from '@/lib/format';
import { toast } from 'sonner';
import { DateRangeFilter } from '@/components/DateRangeFilter';

const getAccountIcon = (type: string) => {
  switch (type) {
    case 'cash': return Wallet;
    case 'card': return CreditCard;
    case 'savings': return PiggyBank;
    case 'investment': return TrendingUp;
    default: return Wallet;
  }
};

export function TransactionsPage() {
  const { t } = useTranslation();
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState<'all' | 'expense' | 'income'>('all');
  const [accountFilter, setAccountFilter] = useState<string>('all');
  const [dateRange, setDateRange] = useState<{ start_date: string; end_date: string } | null>(null);

  // Edit dialog state
  const [editDialogOpen, setEditDialogOpen] = useState(false);
  const [editingTransaction, setEditingTransaction] = useState<Transaction | null>(null);
  const [editAmount, setEditAmount] = useState('');
  const [editCategoryId, setEditCategoryId] = useState('');
  const [editDescription, setEditDescription] = useState('');
  const [editDate, setEditDate] = useState('');
  const [editCashback, setEditCashback] = useState('');
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    accountsApi.getAll().then(setAccounts).catch(console.error);
  }, []);

  const fetchTransactions = async () => {
    setLoading(true);
    try {
      const params: Record<string, unknown> = { per_page: 100 };
      if (filter !== 'all') params.type = filter;
      if (accountFilter !== 'all') params.account_id = parseInt(accountFilter);
      if (dateRange) {
        params.start_date = dateRange.start_date;
        params.end_date = dateRange.end_date;
      }
      const data = await transactionsApi.getAll(params as Parameters<typeof transactionsApi.getAll>[0]);
      setTransactions(data);
    } catch (error) {
      console.error('Failed to fetch transactions:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTransactions();
  }, [filter, accountFilter, dateRange]);

  const openEditDialog = async (transaction: Transaction) => {
    setEditingTransaction(transaction);
    setEditAmount(transaction.amount.toString());
    setEditCategoryId(transaction.category?.id.toString() || '');
    setEditDescription(transaction.description || '');
    setEditDate(transaction.transaction_date);
    setEditCashback(transaction.cashback_amount?.toString() || '');
    
    // Fetch categories for this type
    try {
      const cats = await categoriesApi.getAll(transaction.transaction_type);
      setCategories(cats);
    } catch (error) {
      console.error('Failed to fetch categories:', error);
    }
    
    setEditDialogOpen(true);
  };

  const handleUpdate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingTransaction) return;

    setSaving(true);
    try {
      await transactionsApi.update(editingTransaction.id, {
        amount: parseFloat(editAmount),
        category_id: parseInt(editCategoryId),
        description: editDescription,
        transaction_date: editDate,
        cashback_amount: editingTransaction.transaction_type === 'expense' && editCashback ? parseFloat(editCashback) : undefined,
      });
      toast.success(t('common.save'));
      setEditDialogOpen(false);
      fetchTransactions();
    } catch (error) {
      console.error('Failed to update transaction:', error);
      toast.error(t('errors.generic'));
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id: number) => {
    if (!confirm(t('transactions.deleteConfirm'))) return;

    try {
      await transactionsApi.delete(id);
      toast.success(t('common.delete'));
      fetchTransactions();
    } catch (error) {
      console.error('Failed to delete transaction:', error);
      toast.error(t('errors.generic'));
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">{t('transactions.title')}</h1>
          <p className="text-gray-500">{t('transactions.allTypes')}</p>
        </div>
        <Button asChild>
          <Link to="/transactions/new">
            <Plus className="w-4 h-4 mr-2" />
            {t('common.add')}
          </Link>
        </Button>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-4 items-center">
        <Tabs value={filter} onValueChange={(v) => setFilter(v as typeof filter)}>
          <TabsList>
            <TabsTrigger value="all">{t('common.all')}</TabsTrigger>
            <TabsTrigger value="expense">{t('transactions.expense')}</TabsTrigger>
            <TabsTrigger value="income">{t('transactions.income')}</TabsTrigger>
          </TabsList>
        </Tabs>

        <DateRangeFilter onChange={setDateRange} />

        <Select value={accountFilter} onValueChange={setAccountFilter}>
          <SelectTrigger className="w-[180px]">
            <SelectValue placeholder={t('accounts.title')} />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="all">{t('accounts.title')}</SelectItem>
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

      {/* Transactions List */}
      <Card>
        <CardHeader>
          <CardTitle>{t('transactions.title')}</CardTitle>
        </CardHeader>
        <CardContent>
          {loading ? (
            <div className="flex items-center justify-center py-8">
              <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
            </div>
          ) : transactions.length === 0 ? (
            <p className="text-gray-500 text-center py-8">{t('transactions.noTransactions')}</p>
          ) : (
            <div className="space-y-2">
              {transactions.map((transaction) => (
                <div
                  key={transaction.id}
                  className="flex items-center justify-between p-4 rounded-lg border hover:bg-gray-50 transition-colors group"
                >
                  <div className="flex items-center gap-4">
                    <div
                      className="w-12 h-12 rounded-full flex items-center justify-center"
                      style={{ 
                        backgroundColor: transaction.category?.color 
                          ? transaction.category.color + '20' 
                          : '#f3f4f6' 
                      }}
                    >
                      {transaction.transaction_type === 'income' ? (
                        <ArrowUpRight className="w-6 h-6 text-green-600" />
                      ) : (
                        <ArrowDownRight className="w-6 h-6 text-red-600" />
                      )}
                    </div>
                    <div>
                      <p className="font-medium text-gray-900">
                        {transaction.category?.name || 'Без категории'}
                      </p>
                      <div className="flex items-center gap-2 text-sm text-gray-500">
                        {transaction.account && (
                          <>
                            <span className="flex items-center gap-1">
                              {(() => {
                                const Icon = getAccountIcon(transaction.account.account_type);
                                return <Icon className="w-3 h-3" style={{ color: transaction.account.color }} />;
                              })()}
                              {transaction.account.name}
                            </span>
                            <span>•</span>
                          </>
                        )}
                        <span>{transaction.description || formatDate(transaction.transaction_date)}</span>
                      </div>
                    </div>
                  </div>
                  <div className="flex items-center gap-4">
                    <div className="text-right">
                      <p
                        className={`font-semibold text-lg ${
                          transaction.transaction_type === 'income'
                            ? 'text-green-600'
                            : 'text-red-600'
                        }`}
                      >
                        {transaction.transaction_type === 'income' ? '+' : '-'}
                        {formatCurrency(transaction.amount, transaction.currency)}
                      </p>
                      <p className="text-sm text-gray-400">
                        {formatDate(transaction.transaction_date)}
                      </p>
                      {transaction.cashback_amount && transaction.cashback_amount > 0 && (
                        <p className="text-xs text-green-600">
                          {t('transactions.cashback')}: +{formatCurrency(transaction.cashback_amount, transaction.currency)}
                        </p>
                      )}
                    </div>
                    <DropdownMenu>
                      <DropdownMenuTrigger asChild>
                        <Button
                          variant="ghost"
                          size="icon"
                          className="opacity-0 group-hover:opacity-100 transition-opacity"
                        >
                          <MoreVertical className="w-4 h-4" />
                        </Button>
                      </DropdownMenuTrigger>
                      <DropdownMenuContent align="end">
                        <DropdownMenuItem onClick={() => openEditDialog(transaction)}>
                          <Pencil className="w-4 h-4 mr-2" />
                          {t('common.edit')}
                        </DropdownMenuItem>
                        <DropdownMenuItem
                          onClick={() => handleDelete(transaction.id)}
                          className="text-red-600"
                        >
                          <Trash2 className="w-4 h-4 mr-2" />
                          {t('common.delete')}
                        </DropdownMenuItem>
                      </DropdownMenuContent>
                    </DropdownMenu>
                  </div>
                </div>
              ))}
            </div>
          )}
        </CardContent>
      </Card>

      {/* Edit Dialog */}
      <Dialog open={editDialogOpen} onOpenChange={setEditDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{t('transactions.editTransaction')}</DialogTitle>
          </DialogHeader>
          <form onSubmit={handleUpdate} className="space-y-4">
            <div className="space-y-2">
              <Label htmlFor="edit-amount">{t('transactions.amount')}</Label>
              <Input
                id="edit-amount"
                type="number"
                value={editAmount}
                onChange={(e) => setEditAmount(e.target.value)}
                min="0"
                step="0.01"
                required
              />
            </div>

            <div className="space-y-2">
              <Label>{t('transactions.category')}</Label>
              <Select value={editCategoryId} onValueChange={setEditCategoryId}>
                <SelectTrigger>
                  <SelectValue placeholder={t('transactions.category')} />
                </SelectTrigger>
                <SelectContent>
                  {categories.map((category) => (
                    <SelectItem key={category.id} value={category.id.toString()}>
                      <div className="flex items-center gap-2">
                        <div
                          className="w-3 h-3 rounded-full"
                          style={{ backgroundColor: category.color }}
                        />
                        {category.name}
                      </div>
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>

            <div className="space-y-2">
              <Label htmlFor="edit-date">{t('transactions.date')}</Label>
              <Input
                id="edit-date"
                type="date"
                value={editDate}
                onChange={(e) => setEditDate(e.target.value)}
              />
            </div>

            <div className="space-y-2">
              <Label htmlFor="edit-description">{t('transactions.description')}</Label>
              <Input
                id="edit-description"
                value={editDescription}
                onChange={(e) => setEditDescription(e.target.value)}
                placeholder={t('transactions.description')}
              />
            </div>

            {editingTransaction?.transaction_type === 'expense' && (
              <div className="space-y-2">
                <Label htmlFor="edit-cashback">{t('transactions.cashback')}</Label>
                <Input
                  id="edit-cashback"
                  type="number"
                  value={editCashback}
                  onChange={(e) => setEditCashback(e.target.value)}
                  placeholder="0"
                  min="0"
                  step="1"
                />
              </div>
            )}

            <div className="flex gap-2">
              <Button type="button" variant="outline" onClick={() => setEditDialogOpen(false)} className="flex-1">
                {t('common.cancel')}
              </Button>
              <Button type="submit" className="flex-1" disabled={saving}>
                {saving ? t('common.loading') : t('common.save')}
              </Button>
            </div>
          </form>
        </DialogContent>
      </Dialog>
    </div>
  );
}
