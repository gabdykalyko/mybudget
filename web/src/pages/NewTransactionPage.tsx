import { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { transactionsApi } from '@/api/transactions';
import { categoriesApi } from '@/api/categories';
import { accountsApi } from '@/api/accounts';
import type { Category, Account } from '@/types';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ArrowLeft, Wallet, CreditCard, PiggyBank, TrendingUp } from 'lucide-react';
import { toast } from 'sonner';

export function NewTransactionPage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  
  const [type, setType] = useState<'expense' | 'income'>(
    (searchParams.get('type') as 'expense' | 'income') || 'expense'
  );
  const [amount, setAmount] = useState('');
  const [categoryId, setCategoryId] = useState('');
  const [accountId, setAccountId] = useState('');
  const [description, setDescription] = useState('');
  const [date, setDate] = useState(new Date().toISOString().split('T')[0]);
  const [cashback, setCashback] = useState('');
  const currency = 'KZT'; // Only KZT supported
  
  const [categories, setCategories] = useState<Category[]>([]);
  const [accounts, setAccounts] = useState<Account[]>([]);
  const [loading, setLoading] = useState(false);

  const getAccountIcon = (accountType: string) => {
    switch (accountType) {
      case 'cash': return Wallet;
      case 'card': return CreditCard;
      case 'savings': return PiggyBank;
      case 'investment': return TrendingUp;
      default: return Wallet;
    }
  };

  useEffect(() => {
    const fetchData = async () => {
      try {
        const [categoriesData, accountsData] = await Promise.all([
          categoriesApi.getAll(type),
          accountsApi.getAll(),
        ]);
        setCategories(categoriesData);
        setAccounts(accountsData);
        setCategoryId('');
      } catch (error) {
        console.error('Failed to fetch data:', error);
      }
    };
    fetchData();
  }, [type]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    if (!amount || !categoryId) {
      toast.error(t('errors.required'));
      return;
    }

    setLoading(true);
    try {
      await transactionsApi.create({
        amount: parseFloat(amount),
        category_id: parseInt(categoryId),
        account_id: accountId ? parseInt(accountId) : undefined,
        transaction_type: type,
        currency,
        description,
        transaction_date: date,
        cashback_amount: type === 'expense' && cashback ? parseFloat(cashback) : undefined,
      });
      toast.success(t('common.save'));
      navigate('/transactions');
    } catch (error) {
      console.error('Failed to create transaction:', error);
      toast.error(t('errors.generic'));
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="max-w-md mx-auto space-y-4">
      <div className="flex items-center gap-3">
        <Button variant="ghost" size="icon" onClick={() => navigate(-1)}>
          <ArrowLeft className="w-5 h-5" />
        </Button>
        <h1 className="text-xl font-bold text-gray-900">{t('transactions.new')}</h1>
      </div>

      <Card>
        <CardContent className="pt-4">
          <form onSubmit={handleSubmit} className="space-y-4">
            {/* Type */}
            <Tabs value={type} onValueChange={(v) => setType(v as typeof type)}>
              <TabsList className="w-full">
                <TabsTrigger value="expense" className="flex-1">{t('transactions.expense')}</TabsTrigger>
                <TabsTrigger value="income" className="flex-1">{t('transactions.income')}</TabsTrigger>
              </TabsList>
            </Tabs>

            {/* Amount */}
            <div className="space-y-1">
              <Label htmlFor="amount" className="text-sm">{t('transactions.amount')} *</Label>
              <Input
                id="amount"
                type="number"
                placeholder="0"
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
                className="text-lg font-semibold"
                min="0"
                step="1"
                required
              />
            </div>

            {/* Category & Account row */}
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <Label className="text-sm">{t('transactions.category')} *</Label>
                <Select value={categoryId} onValueChange={setCategoryId} required>
                  <SelectTrigger>
                    <SelectValue placeholder={t('transactions.category')} />
                  </SelectTrigger>
                  <SelectContent>
                    {categories.map((category) => {
                      const hasSubcategories = category.subcategories && category.subcategories.length > 0;
                      return (
                        <div key={category.id}>
                          {hasSubcategories ? (
                            <div className="px-2 py-1 text-xs font-semibold text-gray-500 flex items-center gap-1.5">
                              <div
                                className="w-2 h-2 rounded-full"
                                style={{ backgroundColor: category.color }}
                              />
                              {category.name}
                            </div>
                          ) : (
                            <SelectItem value={category.id.toString()}>
                              <div className="flex items-center gap-1.5">
                                <div
                                  className="w-2 h-2 rounded-full"
                                  style={{ backgroundColor: category.color }}
                                />
                                {category.name}
                              </div>
                            </SelectItem>
                          )}
                          {hasSubcategories && category.subcategories?.map((sub) => (
                            <SelectItem key={sub.id} value={sub.id.toString()} className="pl-5">
                              <div className="flex items-center gap-1.5">
                                <div
                                  className="w-2 h-2 rounded-full"
                                  style={{ backgroundColor: sub.color }}
                                />
                                {sub.name}
                              </div>
                            </SelectItem>
                          ))}
                        </div>
                      );
                    })}
                  </SelectContent>
                </Select>
              </div>

              <div className="space-y-1">
                <Label className="text-sm">{t('transactions.account')}</Label>
                <Select value={accountId} onValueChange={setAccountId}>
                  <SelectTrigger>
                    <SelectValue placeholder={t('transactions.account')} />
                  </SelectTrigger>
                  <SelectContent>
                    {accounts.map((account) => {
                      const Icon = getAccountIcon(account.account_type);
                      return (
                        <SelectItem key={account.id} value={account.id.toString()}>
                          <div className="flex items-center gap-1.5">
                            <Icon className="w-3 h-3" style={{ color: account.color }} />
                            {account.name}
                          </div>
                        </SelectItem>
                      );
                    })}
                  </SelectContent>
                </Select>
              </div>
            </div>

            {/* Date & Description row */}
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <Label htmlFor="date" className="text-sm">{t('transactions.date')}</Label>
                <Input
                  id="date"
                  type="date"
                  value={date}
                  onChange={(e) => setDate(e.target.value)}
                />
              </div>

              <div className="space-y-1">
                <Label htmlFor="description" className="text-sm">{t('transactions.description')}</Label>
                <Input
                  id="description"
                  placeholder={t('transactions.description')}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                />
              </div>
            </div>

            {/* Cashback (only for expenses) */}
            {type === 'expense' && (
              <div className="space-y-1">
                <Label htmlFor="cashback" className="text-sm">{t('transactions.cashback')}</Label>
                <Input
                  id="cashback"
                  type="number"
                  placeholder="0"
                  value={cashback}
                  onChange={(e) => setCashback(e.target.value)}
                  min="0"
                  step="1"
                />
              </div>
            )}

            {/* Submit */}
            <Button type="submit" className="w-full" disabled={loading}>
              {loading ? t('common.loading') : t('common.save')}
            </Button>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}

