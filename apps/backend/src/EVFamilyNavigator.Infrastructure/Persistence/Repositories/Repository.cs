using EVFamilyNavigator.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
namespace EVFamilyNavigator.Infrastructure.Persistence.Repositories;
/// <summary>Generic repository + Unit of Work. Domain services use these, never
/// DbContext directly, so persistence can be swapped in tests.</summary>
public interface IRepository<T> where T : class
{
    Task<T?> GetByIdAsync(Guid id, CancellationToken ct);
    Task<IReadOnlyList<T>> ListAsync(CancellationToken ct);
    Task AddAsync(T entity, CancellationToken ct);
    void Remove(T entity);
}
public sealed class Repository<T>(AppDbContext db) : IRepository<T> where T : class
{
    public async Task<T?> GetByIdAsync(Guid id, CancellationToken ct) => await db.Set<T>().FindAsync([id], ct);
    public async Task<IReadOnlyList<T>> ListAsync(CancellationToken ct) => await db.Set<T>().ToListAsync(ct);
    public async Task AddAsync(T entity, CancellationToken ct) => await db.Set<T>().AddAsync(entity, ct);
    public void Remove(T entity) => db.Set<T>().Remove(entity);
}
public interface IUnitOfWork { Task<int> SaveChangesAsync(CancellationToken ct); }
public sealed class UnitOfWork(AppDbContext db) : IUnitOfWork
{
    public Task<int> SaveChangesAsync(CancellationToken ct) => db.SaveChangesAsync(ct);
}
