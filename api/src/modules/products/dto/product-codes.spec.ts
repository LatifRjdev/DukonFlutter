import 'reflect-metadata';
import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import { CreateProductDto } from './create-product.dto';
import { UpdateProductDto } from './update-product.dto';

describe('product codes', () => {
  it.each([
    ['create', CreateProductDto],
    ['update', UpdateProductDto],
  ])('should treat an empty code as none on %s', (_, Dto) => {
    const dto = plainToInstance(Dto as typeof CreateProductDto, {
      name: 'Чай',
      sellPrice: 5,
      sku: '',
      barcode: '  ',
    });

    expect(validateSync(dto)).toEqual([]);
    expect(dto.sku).toBeNull();
    expect(dto.barcode).toBeNull();
  });

  it('should keep a real code', () => {
    const dto = plainToInstance(CreateProductDto, { sku: ' A-1 ' });

    expect(dto.sku).toBe('A-1');
    expect(dto.barcode).toBeUndefined();
  });
});
