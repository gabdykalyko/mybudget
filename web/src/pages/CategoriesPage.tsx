import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { categoriesApi } from '@/api/categories';
import type { Category } from '@/types';
import { Button } from '@/components/ui/button';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Dialog, DialogContent, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  Plus, Trash2, Pencil,
  Utensils, ShoppingCart, Car, Home, Smartphone,
  Gamepad2, Shirt, HeartPulse, GraduationCap, Bike,
  Laptop, Plane, Gift, Banknote, TrendingUp, Circle,
  type LucideIcon
} from 'lucide-react';
import { toast } from 'sonner';

const COLORS = [
  '#ef4444', '#f97316', '#eab308', '#84cc16', '#22c55e',
  '#14b8a6', '#06b6d4', '#0ea5e9', '#6366f1', '#8b5cf6',
  '#a855f7', '#d946ef', '#ec4899', '#6b7280'
];

const ICON_MAP: Record<string, LucideIcon> = {
  'utensils': Utensils,
  'shopping-cart': ShoppingCart,
  'car': Car,
  'home': Home,
  'smartphone': Smartphone,
  'gamepad-2': Gamepad2,
  'shirt': Shirt,
  'heart-pulse': HeartPulse,
  'graduation-cap': GraduationCap,
  'bike': Bike,
  'laptop': Laptop,
  'plane': Plane,
  'gift': Gift,
  'banknote': Banknote,
  'trending-up': TrendingUp,
  'circle': Circle,
};

const ICONS = Object.keys(ICON_MAP);

export function CategoriesPage() {
  const { t } = useTranslation();
  const [categories, setCategories] = useState<Category[]>([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState<'expense' | 'income'>('expense');
  const [dialogOpen, setDialogOpen] = useState(false);
  const [editingCategory, setEditingCategory] = useState<Category | null>(null);

  // Category form
  const [formName, setFormName] = useState('');
  const [formColor, setFormColor] = useState(COLORS[0]);
  const [formIcon, setFormIcon] = useState(ICONS[0]);
  const [formParentId, setFormParentId] = useState<number | null>(null);
  const [saving, setSaving] = useState(false);

  const fetchCategories = async () => {
    setLoading(true);
    try {
      const data = await categoriesApi.getAll(filter);
      setCategories(data);
    } catch (error) {
      console.error('Failed to fetch categories:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchCategories();
  }, [filter]);

  const openCreateDialog = (parentId?: number) => {
    setEditingCategory(null);
    setFormName('');
    setFormColor(COLORS[0]);
    setFormIcon(ICONS[0]);
    setFormParentId(parentId ?? null);
    setDialogOpen(true);
  };

  const openEditDialog = (category: Category) => {
    setEditingCategory(category);
    setFormName(category.name);
    setFormColor(category.color);
    setFormIcon(category.icon);
    setFormParentId(category.parent_id ?? null);
    setDialogOpen(true);
  };

  // Get top-level categories (no parent) that don't have subcategories themselves
  const topLevelCategories = categories.filter(c => !c.parent_id);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formName.trim()) return;

    setSaving(true);
    try {
      if (editingCategory) {
        await categoriesApi.update(editingCategory.id, {
          name: formName.trim(),
          color: formColor,
          icon: formIcon,
        });
        toast.success(t('common.save'));
      } else {
        await categoriesApi.create({
          name: formName.trim(),
          category_type: filter,
          color: formColor,
          icon: formIcon,
          parent_id: formParentId,
        });
        toast.success(t('common.create'));
      }
      setDialogOpen(false);
      setEditingCategory(null);
      setFormParentId(null);
      fetchCategories();
    } catch (error) {
      console.error('Failed to save category:', error);
      toast.error(t('errors.generic'));
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id: number) => {
    if (!confirm(t('categories.deleteConfirm'))) return;

    try {
      await categoriesApi.delete(id);
      toast.success(t('common.delete'));
      fetchCategories();
    } catch (error: unknown) {
      const err = error as { response?: { data?: { error?: string } } };
      toast.error(err?.response?.data?.error || t('errors.generic'));
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">{t('categories.title')}</h1>
          <p className="text-gray-500">{t('categories.title')}</p>
        </div>
        <Button onClick={() => openCreateDialog()}>
          <Plus className="w-4 h-4 mr-2" />
          {t('common.add')}
        </Button>
        <Dialog open={dialogOpen} onOpenChange={setDialogOpen}>
          <DialogContent>
            <DialogHeader>
              <DialogTitle>
                {editingCategory ? t('categories.editCategory') : t('categories.newCategory')}
              </DialogTitle>
            </DialogHeader>
            <form onSubmit={handleSubmit} className="space-y-4">
              <div className="space-y-2">
                <Label htmlFor="name">{t('categories.name')}</Label>
                <Input
                  id="name"
                  placeholder={t('categories.name')}
                  value={formName}
                  onChange={(e) => setFormName(e.target.value)}
                  required
                />
              </div>

              {/* Parent category selector - only show when creating, not editing */}
              {!editingCategory && (
                <div className="space-y-2">
                  <Label>{t('categories.parentCategory')}</Label>
                  <Select
                    value={formParentId?.toString() ?? 'none'}
                    onValueChange={(v) => setFormParentId(v === 'none' ? null : parseInt(v))}
                  >
                    <SelectTrigger>
                      <SelectValue placeholder={t('categories.noParent')} />
                    </SelectTrigger>
                    <SelectContent>
                      <SelectItem value="none">{t('categories.noParent')}</SelectItem>
                      {topLevelCategories.map((cat) => (
                          <SelectItem key={cat.id} value={cat.id.toString()}>
                            <div className="flex items-center gap-2">
                              <div
                                className="w-3 h-3 rounded-full"
                                style={{ backgroundColor: cat.color }}
                              />
                              {cat.name}
                            </div>
                          </SelectItem>
                        ))}
                    </SelectContent>
                  </Select>
                </div>
              )}

              <div className="space-y-2">
                <Label>{t('categories.color')}</Label>
                <div className="flex flex-wrap gap-2">
                  {COLORS.map((color) => (
                    <button
                      key={color}
                      type="button"
                      onClick={() => setFormColor(color)}
                      className={`w-8 h-8 rounded-full transition-transform ${
                        formColor === color ? 'scale-125 ring-2 ring-offset-2 ring-gray-400' : ''
                      }`}
                      style={{ backgroundColor: color }}
                    />
                  ))}
                </div>
              </div>

              <div className="space-y-2">
                <Label>{t('categories.icon')}</Label>
                <div className="flex flex-wrap gap-2">
                  {ICONS.map((icon) => {
                    const IconComponent = ICON_MAP[icon];
                    return (
                      <button
                        key={icon}
                        type="button"
                        onClick={() => setFormIcon(icon)}
                        className={`w-10 h-10 rounded-lg border-2 flex items-center justify-center ${
                          formIcon === icon
                            ? 'border-indigo-500 bg-indigo-50 text-indigo-600'
                            : 'border-gray-200 hover:border-gray-300 text-gray-600'
                        }`}
                      >
                        <IconComponent className="w-5 h-5" />
                      </button>
                    );
                  })}
                </div>
              </div>

              <Button type="submit" className="w-full" disabled={saving}>
                {saving ? t('common.loading') : editingCategory ? t('common.save') : t('common.create')}
              </Button>
            </form>
          </DialogContent>
        </Dialog>
      </div>

      {/* Filter */}
      <Tabs value={filter} onValueChange={(v) => setFilter(v as typeof filter)}>
        <TabsList>
          <TabsTrigger value="expense">{t('categories.expense')}</TabsTrigger>
          <TabsTrigger value="income">{t('categories.income')}</TabsTrigger>
        </TabsList>
      </Tabs>

      {/* Categories List */}
      {loading ? (
        <div className="flex items-center justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600" />
        </div>
      ) : categories.length === 0 ? (
        <p className="text-gray-500 text-center py-8">{t('categories.noCategories')}</p>
      ) : (
        <div className="border rounded-lg divide-y">
          {categories.map((category) => (
            <div key={category.id}>
              {/* Parent Category Row */}
              <div className="group flex items-center justify-between px-3 py-2 hover:bg-gray-50">
                <div className="flex items-center gap-2">
                  {(() => {
                    const IconComponent = ICON_MAP[category.icon] || Circle;
                    return <IconComponent className="w-4 h-4" style={{ color: category.color }} />;
                  })()}
                  <span className="text-sm font-medium">{category.name}</span>
                </div>
                <div className="flex gap-0.5 opacity-0 group-hover:opacity-100 transition-opacity">
                  <Button
                    variant="ghost"
                    size="icon"
                    className="h-7 w-7 text-indigo-500 hover:text-indigo-600 hover:bg-indigo-50"
                    onClick={() => openCreateDialog(category.id)}
                    title={t('categories.addSubcategory')}
                  >
                    <Plus className="w-3.5 h-3.5" />
                  </Button>
                  {!category.is_default && (
                    <Button
                      variant="ghost"
                      size="icon"
                      className="h-7 w-7 text-gray-500 hover:text-gray-600"
                      onClick={() => openEditDialog(category)}
                    >
                      <Pencil className="w-3.5 h-3.5" />
                    </Button>
                  )}
                  <Button
                    variant="ghost"
                    size="icon"
                    className="h-7 w-7 text-red-500 hover:text-red-600"
                    onClick={() => handleDelete(category.id)}
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </Button>
                </div>
              </div>
              {/* Subcategories */}
              {category.subcategories?.map((sub) => (
                <div
                  key={sub.id}
                  className="group flex items-center justify-between pl-8 pr-3 py-1.5 hover:bg-gray-50 bg-gray-50/50"
                >
                  <div className="flex items-center gap-2">
                    {(() => {
                      const IconComponent = ICON_MAP[sub.icon] || Circle;
                      return <IconComponent className="w-3.5 h-3.5" style={{ color: sub.color }} />;
                    })()}
                    <span className="text-sm text-gray-600">{sub.name}</span>
                  </div>
                  <div className="flex gap-0.5 opacity-0 group-hover:opacity-100 transition-opacity">
                    {!sub.is_default && (
                      <Button
                        variant="ghost"
                        size="icon"
                        className="h-6 w-6 text-gray-500 hover:text-gray-600"
                        onClick={() => openEditDialog(sub)}
                      >
                        <Pencil className="w-3 h-3" />
                      </Button>
                    )}
                    <Button
                      variant="ghost"
                      size="icon"
                      className="h-6 w-6 text-red-500 hover:text-red-600"
                      onClick={() => handleDelete(sub.id)}
                    >
                      <Trash2 className="w-3 h-3" />
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          ))}
        </div>
      )}
    </div>
  );
}







