import Foundation

enum CodeKeywords {
    static let swift = """
        let var func class struct enum protocol extension import return if else guard switch case \
        default for in while repeat break continue throw throws rethrows try catch do async await \
        actor public private internal fileprivate open static final init deinit self Self super nil \
        true false some any where typealias associatedtype inout mutating nonmutating lazy weak \
        unowned override required convenience is as defer subscript get set willSet didSet
        """
    static let script = """
        const let var function return if else for while do switch case default break continue new \
        this class extends super import export from as async await try catch finally throw typeof \
        instanceof in of null undefined true false yield delete void interface type enum implements \
        public private protected readonly static
        """
    static let java = """
        public private protected class interface enum extends implements static final void int long \
        double float boolean char byte short new return if else for while do switch case default \
        break continue try catch finally throw throws import package this super null true false var \
        record abstract
        """
    static let kotlin = """
        fun val var class object interface data sealed open override private public internal \
        protected return if else when for while do in is as try catch finally throw import package \
        this super null true false suspend companion
        """
    static let csharp = """
        using namespace class struct interface enum public private protected internal static readonly \
        const void int string bool var new return if else for foreach while do switch case default \
        break continue try catch finally throw this base null true false async await
        """
    static let go = """
        package import func var const type struct interface map chan go defer return if else for \
        range switch case default break continue select nil true false
        """
    static let rust = """
        fn let mut const static struct enum trait impl pub use mod crate self Self super return if \
        else match for while loop in break continue as ref move async await dyn where unsafe true \
        false None Some Ok Err
        """
    static let c = """
        int char float double void long short unsigned signed struct union enum typedef const static \
        extern return if else for while do switch case default break continue sizeof include define \
        class public private protected virtual template typename namespace using new delete nullptr \
        true false auto
        """
    static let php = """
        function class public private protected static return if else elseif foreach for while echo \
        new use namespace null true false array
        """
    static let python = """
        def class return if elif else for while in not and or is import from as with try except \
        finally raise lambda None True False pass break continue global nonlocal yield async await \
        self
        """
    static let ruby = """
        def class module end if elsif else unless while until for in do return yield begin rescue \
        ensure raise require nil true false self and or not then case when
        """
    static let shell = """
        if then else elif fi for while do done case esac in function return export local echo exit \
        sudo cd
        """
    static let yaml = "true false null yes no on off FROM RUN COPY CMD ENV WORKDIR EXPOSE"
    static let sql = """
        select from where insert into values update set delete create table alter drop join left \
        right inner outer on group by order having limit as and or not null is in like distinct \
        count sum avg min max primary key foreign references index
        """
}
