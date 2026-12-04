import type { LucideIcon } from 'lucide-react';
import {
  ArchiveRestore,
  Briefcase,
  Circle,
  CloudOff,
  FilePlus2,
  FileText,
  Folder,
  FolderHeart,
  GraduationCap,
  Heart,
  Home,
  Image as ImageIcon,
  Info,
  LayoutGrid,
  Lock,
  Newspaper,
  ReceiptText,
  RefreshCw,
  Search,
  Settings,
  SlidersHorizontal,
  Star,
  User,
} from 'lucide-react';

export interface MenuItemModel {
  id: string;
  label: string;
  iconName: string;
  visible: boolean;
  order: number;
}

export const kMenuIcons: Record<string, LucideIcon> = {
  folder: Folder,
  note_add: FilePlus2,
  description: FileText,
  system_update: RefreshCw,
  tune: SlidersHorizontal,
  settings: Settings,
  star: Star,
  favorite: Heart,
  lock: Lock,
  cloud_off: CloudOff,
  home: Home,
  category: LayoutGrid,
  search: Search,
  backup: ArchiveRestore,
  info: Info,
  person: User,
  work: Briefcase,
  school: GraduationCap,
  receipt: ReceiptText,
  photo: ImageIcon,
  article: Newspaper,
  folder_special: FolderHeart,
  circle: Circle,
};

export const kMenuIconLabels: Record<string, string> = {
  folder: 'Folder',
  note_add: 'Add note',
  description: 'Document',
  system_update: 'Update',
  tune: 'Customize',
  settings: 'Settings',
  star: 'Star',
  favorite: 'Favorite',
  lock: 'Lock',
  cloud_off: 'Offline',
  home: 'Home',
  category: 'Category',
  search: 'Search',
  backup: 'Backup',
  info: 'Info',
  person: 'Person',
  work: 'Work',
  school: 'School',
  receipt: 'Receipt',
  photo: 'Photo',
  article: 'Article',
  folder_special: 'Special folder',
  circle: 'Circle',
};

export function iconForName(name: string): LucideIcon {
  return kMenuIcons[name] ?? Circle;
}

export const kCustomizableMenuIds: readonly string[] = [
  'documents',
  'add',
  'update',
  'customize',
  'settings',
];

export function defaultMenuItems(): MenuItemModel[] {
  return [
    {
      id: 'documents',
      label: 'Documents',
      iconName: 'folder',
      visible: true,
      order: 0,
    },
    {
      id: 'add',
      label: 'Add document',
      iconName: 'note_add',
      visible: true,
      order: 1,
    },
    {
      id: 'update',
      label: 'Update',
      iconName: 'system_update',
      visible: true,
      order: 2,
    },
    {
      id: 'customize',
      label: 'Customize menu',
      iconName: 'tune',
      visible: true,
      order: 3,
    },
    {
      id: 'settings',
      label: 'Settings',
      iconName: 'settings',
      visible: true,
      order: 4,
    },
  ];
}

export function menuItemFromJson(json: Record<string, unknown>): MenuItemModel {
  return {
    id: typeof json.id === 'string' ? json.id : '',
    label: typeof json.label === 'string' ? json.label : '',
    iconName: typeof json.iconName === 'string' ? json.iconName : 'circle',
    visible: typeof json.visible === 'boolean' ? json.visible : true,
    order: typeof json.order === 'number' && Number.isFinite(json.order) ? json.order : 0,
  };
}
